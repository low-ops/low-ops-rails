source "https://rubygems.org"

gem "rails", "~> 8.1.3", ">= 8.1.3.1"
gem "puma", ">= 7.0"
gem "sqlite3", ">= 2.1"
gem "pg", "~> 1.6"
gem "bootsnap", require: false
gem "dotenv-rails"
gem "aws-sdk-s3", "~> 1.205"
gem "tzinfo-data", platforms: %i[ windows jruby ]

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
end
