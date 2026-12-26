require "csv"

require "net/http"
require "tempfile"
require "uri"
require "zip"

module Swisstopo
  class Streets
    STRASSEN = File.join(__dir__, "..", "..", "amtliches-strassenverzeichnis_ch_2056.csv").freeze
    STRASSEN_URI = URI.parse("https://data.geo.admin.ch/ch.swisstopo.amtliches-strassenverzeichnis/amtliches-strassenverzeichnis_ch/amtliches-strassenverzeichnis_ch_2056.csv.zip")

    Street = Struct.new(:id, :name, :zip, :city, :zip_label, :municipality, :canton)

    attr_reader :streets, :cities, :addresses

    @street_cache = {}
    @city_cache = {}
    @address_cache = {}

    def self.street_cache
      @street_cache
    end

    def self.city_cache
      @city_cache
    end

    def self.address_cache
      @address_cache
    end

    def initialize(filename = STRASSEN, download: false)
      if download
        safe_uri_open(STRASSEN_URI) do |zip_file|
          Zip::File.open(zip_file.path) do |zip|
            entry = zip.find(&:file?)
            raise "no file found in ZIP #{STRASSEN_URI}" unless entry

            entry.get_input_stream do |csv_io|
              set_caches(csv_io, key: Swisstopo::Streets::STRASSEN_URI)
            end
          end
        end
      else
        path = File.expand_path(filename, __dir__)
        set_caches(File.open(path), key: path)
      end
    end

    # lookup returns the matching addresses. An empty zip or city is not checked.
    def lookup(street, zip = nil, city = nil)
      (@streets[street.downcase] || []).select do |m|
        zip_city_match?(zip, city, m)
      end
    end

    # An empty zip or city is not checked.
    def suggest(prefix, zip = nil, city = nil, limit: 20)
      found = []
      streets.each do |key, matches|
        next unless key.start_with?(prefix.downcase)
        matches.each do |m|
          found << m if zip_city_match?(zip, city, m)
        end
      end
      found.sort_by { |f| [f.name, f.zip] }.take(limit)
    end

    def suggest_city(prefix, limit: 20)
      found = []
      cities.each do |key, matches|
        next unless key.start_with?(prefix.downcase)
        matches.uniq { |m| m.zip_label }.each do |m|
          found << m if m.city.downcase.start_with?(prefix.downcase)
        end
      end
      found
        .uniq { |c| [c.zip, c.city] }
        .sort_by { |f| [f.city, f.zip] }.take(limit)
    end

    def exist?(street, zip, city)
      return false if [street, zip, city].compact.any? { |value| blank?(value) }

      lookup(street, zip.to_s, city).any?
    end

    private

    def blank?(value)
      value.to_s.strip.empty?
    end

    # city_match? also accepts "Buchs" for "Buchs AG".
    def city_match?(official, given)
      (official == given) || official.start_with?(given + " ")
    end

    def zip_city_match?(zip, city, match)
      (blank?(zip) || match.zip == zip) && (blank?(city) || city_match?(match.city, city))
    end

    def safe_uri_open(uri)
      raise ArgumentError, "Block required" unless block_given?
      uri = URI.parse(uri) unless uri.is_a?(URI::HTTP)

      unless uri.is_a?(URI::HTTPS) &&
          uri.host == "data.geo.admin.ch" &&
          uri.port == 443 &&
          uri.userinfo.nil?
        raise ArgumentError, "URL not allowed"
      end

      Tempfile.create(["download", ".zip"], binmode: true) do |file|
        puts "downloading #{uri}"
        Net::HTTP.start(uri.host, uri.port, use_ssl: true,
          open_timeout: 10, read_timeout: 60) do |http|
          http.request(Net::HTTP::Get.new(uri)) do |response|
            response.value # Raises on non-2xx responses, including redirects
            response.read_body { |chunk| file.write(chunk) }
          end
        end

        file.rewind
        yield file
      end
    end

    def set_caches(stream, key:)
      @addresses = self.class.address_cache[key] ||= CSV.new(
        stream,
        headers: true,
        col_sep: ";",
        encoding: "bom|utf-8"
      ).map do |row|
        # the zip_label can be '5000 Aarau' or '7017 Flims Dorf, 7018 Flims Waldhaus'
        zips = row["ZIP_LABEL"].scan(/(\d+)\s+([[[:word:]] ]+)/)
        zips.map do |zip_city|
          Street.new(
            id: row["STR_ESID"],
            name: row["STN_LABEL"],
            zip_label: row["ZIP_LABEL"],
            zip: zip_city.first,
            city: zip_city.last,
            municipality: row["COM_NAME"],
            canton: row["COM_CANTON"]
          )
        end
      end.flatten

      @streets =
        self.class.street_cache[key] ||= self.class.address_cache[key]
          .group_by { |s| s.name.downcase }

      @cities =
        self.class.city_cache[key] ||= self.class.address_cache[key]
          .group_by { |s| s.city.downcase }
    end
  end
end
