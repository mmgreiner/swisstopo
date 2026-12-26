# frozen_string_literal: true

require "minitest/autorun"
require "minitest/mock"
require "tempfile"
require "zip"
require_relative "../lib/swisstopo/streets"

class StreetsTest < Minitest::Test
  CSV_DATA = <<~CSV
    STR_ESID;STN_LABEL;ZIP_LABEL;COM_NAME;COM_CANTON
    1;Bahnhofstrasse;5000 Aarau;Aarau;AG
    2;Dorfstrasse;5036 Oberentfelden;Oberentfelden;AG
    3;Bahnhofstrasse;5001 Aarau;Aarau;AG
    4;Färbeweg;4663 Aarburg,Aarburg,AG
  CSV

  def setup
    @klass = Swisstopo::Streets

    @klass.address_cache.clear
    @klass.street_cache.clear
    @klass.city_cache.clear
  end

  def teardown
    @klass.address_cache.clear
    @klass.street_cache.clear
    @klass.city_cache.clear
  end

  def test_load_from_csv
    Tempfile.create(["streets", ".csv"]) do |file|
      file.write(CSV_DATA)
      file.flush

      streets = @klass.new(file.path)

      assert_equal 4, streets.addresses.size
      assert_equal 3, streets.streets.size
      assert_equal 3, streets.cities.size

      assert_equal 2, streets.lookup("Bahnhofstrasse").size
      assert_equal 1, streets.lookup("Dorfstrasse").size
    end
  end

  def test_load_from_zip
    Tempfile.create(["streets", ".zip"]) do |file|
      Zip::OutputStream.open(file.path) do |zip|
        zip.put_next_entry("streets.csv")
        zip.write(CSV_DATA)
      end

      streets = @klass.allocate
      download = ->(_uri, &block) { block.call(file) }

      streets.stub(:safe_uri_open, download) do
        streets.send(:initialize, download: true)
      end

      assert_equal 4, streets.addresses.size
      assert_equal 2, streets.lookup("Bahnhofstrasse").size

      assert_same streets.addresses,
        @klass.address_cache[@klass::STRASSEN_URI]
    end
  end

  def test_cache_is_reused
    Tempfile.create(["streets", ".csv"]) do |file|
      file.write(CSV_DATA)
      file.flush

      first = @klass.new(file.path)
      second = @klass.new(file.path)

      assert_same first.addresses, second.addresses
      assert_same first.streets, second.streets
      assert_same first.cities, second.cities
    end
  end

  def test_download
    s = Swisstopo::Streets.new(download: true)
    assert s.addresses.size > 230_000
  end

  def test_suggest
    Tempfile.create(["streets", ".csv"]) do |file|
      file.write(CSV_DATA)
      file.flush

      streets = @klass.new(file.path)
      matches = streets.suggest("Bahn", limit: 1)

      assert_equal 1, matches.size
      assert_equal "Bahnhofstrasse", matches.first.name
      assert_equal "5000", matches.first.zip
    end
  end

  def test_exist
    Tempfile.create(["streets", ".csv"]) do |file|
      file.write(CSV_DATA)
      file.flush

      streets = Swisstopo::Streets.new(file.path)
      s = "Bahnhofstrasse"
      c = "Aarau"
      z = 5000
      assert streets.exist?(s, z, c)
      assert streets.exist?(s, nil, c)
      assert streets.exist?(s, z, nil)
    end
  end

  def test_suggest_aar
    Tempfile.create(["streets", ".csv"]) do |file|
      file.write(CSV_DATA)
      file.flush

      streets = Swisstopo::Streets.new(file.path)
      res = streets.suggest_city("aar")
      assert_equal 3, res.size, "returned: #{res.map { |r| [r.zip, r.city] }}"
    end
  end

  def test_suggest_zürich
    streets = Swisstopo::Streets.new
    res = streets.suggest_city("zür")
    assert_equal 20, res.size, "returned: #{res.map { |r| [r.zip, r.city] }}"
  end
end
