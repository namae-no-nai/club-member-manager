source "https://rubygems.org"

gem "rails", "~> 8.0.1"
gem "propshaft"
gem "sqlite3", ">= 2.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "tailwindcss-rails"
gem "jbuilder"
gem "csv"
# Rails 8.0's ActiveSupport::JSON uses JSON.generate(quirks_mode: true),
# which json 3.x removed. Rails 8.1+ is required to use json 3.
gem "json", "< 3"
gem "cpf_cnpj"
gem "webauthn"
gem "wicked_pdf"
gem "wkhtmltopdf-binary"

gem "lockbox"
gem "blind_index"
gem "dotenv-rails"

gem "tzinfo-data", platforms: %i[ mingw jruby ]

gem "solid_cache"
gem "solid_queue"
gem "solid_cable"
gem "kaminari"
gem "bootsnap", require: false

gem "kamal", require: false

gem "thruster", require: false

group :development, :test do
  gem "debug", platforms: %i[ mri mingw ], require: "debug/prelude"

  gem "brakeman", require: false

  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
end

group :test do
  gem "faker"
  gem "capybara"
  gem "selenium-webdriver"
end
