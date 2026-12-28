require "bibtex"
require "cgi"
require "date"

module Jekyll
  class PressCoverageTag < Liquid::Tag
    def render(context)
      site = context.registers.fetch(:site)
      scholar_config = site.config.fetch("scholar")
      source = scholar_config.fetch("source")
      source_path =
        if File.directory?(source)
          source
        else
          File.join(site.source, source.sub(%r{\A/}, ""))
        end
      bibliography_path = File.join(source_path, scholar_config.fetch("bibliography"))
      entries = BibTeX::Bibliography.open(bibliography_path)["@*[blog]"]

      records = []
      seen_urls = {}
      entries.each do |entry|
        entry["blog"].to_s.split("|").each do |mention|
          parts = mention.split("::", -1).map(&:strip)
          unless parts.length == 4 && parts.none?(&:empty?)
            raise Jekyll::Errors::FatalException, "Invalid press coverage record in #{entry.key}: #{mention}"
          end
          outlet, headline, published_on, url = parts

          begin
            date = Date.iso8601(published_on)
          rescue Date::Error
            raise Jekyll::Errors::FatalException,
                  "Invalid press publication date in #{entry.key}: #{published_on}"
          end

          next if seen_urls[url]

          seen_urls[url] = true
          records << {
            date: date,
            outlet: outlet,
            headline: headline,
            url: url,
            order: records.length
          }
        end
      end

      rows = records.sort_by { |record| [-record[:date].jd, record[:order]] }.map do |record|
        %(<li class="press-item"><span class="press-year">#{record[:date].year}</span> ) +
          %(<span class="press-outlet">#{CGI.escapeHTML(record[:outlet])}</span> ) +
          %(<a class="press-headline" href="#{CGI.escapeHTML(record[:url])}" target="_blank" rel="noopener noreferrer">) +
          "#{CGI.escapeHTML(record[:headline])}</a></li>"
      end

      %(<ul class="press-links">#{rows.join("\n")}</ul>)
    end
  end
end

Liquid::Template.register_tag("press_coverage", Jekyll::PressCoverageTag)
