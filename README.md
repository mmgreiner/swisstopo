# Swisstopo

Checks given Swiss addresses against the street directory of [Swisstopo]. It is also used to suggest street and city names given just a short prefix.

It either uses a csv file that comes with the gem, or you can optionally download the latest Strassenverzeichnis.

[Swisstopo]: https://www.swisstopo.admin.ch/en/official-street-directory#Download


## Installation

TODO: Replace `UPDATE_WITH_YOUR_GEM_NAME_IMMEDIATELY_AFTER_RELEASE_TO_RUBYGEMS_ORG` with your gem name right after releasing it to RubyGems.org. Please do not do it earlier due to security reasons. Alternatively, replace this section with instructions to install your gem from git if you don't plan to release to RubyGems.org.

Install the gem and add to the application's Gemfile by executing:

```bash
bundle add swisstopo --github mmgreiner/swisstopo
```

If bundler is not being used to manage dependencies, install the gem by executing:

```bash
gem install swisstopo --github mmgreiner/swisstopo
```

## Usage

TODO: Write usage instructions here

## Data

Download both directories into the project folder before building. Run this again and rebuild to update them.

```bash
curl -fLO https://data.geo.admin.ch/ch.swisstopo.amtliches-strassenverzeichnis/amtliches-strassenverzeichnis_ch/amtliches-strassenverzeichnis_ch_2056.csv.zip
unzip -p amtliches-strassenverzeichnis_ch_2056.csv.zip '*.csv' > streets.csv
rm amtliches-strassenverzeichnis_ch_2056.csv.zip
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/[USERNAME]/swisstopo.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
