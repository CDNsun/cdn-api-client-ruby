# CDNsun CDN API client for Ruby

A Ruby client for the CDNsun CDN API.

## Requirements

Ruby 3.3 or later with Bundler.

## Installation

Clone this repository next to your application and add this line to your application's `Gemfile`:

```ruby
gem "cdnsun", path: "../cdn-api-client-ruby"
```

Run `bundle install` in your application's directory.

## Authentication

Set `CDNSUN_USERNAME` and `CDNSUN_PASSWORD` to your [CDN API credentials](https://cdnsun.com/knowledgebase/api/creating-and-accessing-a-cdn-api), not your dashboard login.

## Usage

Call `get`, `post`, `put` or `delete` with a relative path and optional data. Each call returns the complete decoded JSON response.

### Get CDN service reports

```ruby
require "cdnsun"

client = CDNsun::CdnApiClient.new(ENV.fetch("CDNSUN_USERNAME"), ENV.fetch("CDNSUN_PASSWORD"))
report = client.get("cdns/123/reports", type: "GB", period: "24h")
puts report
```

Replace `123` with your CDN service ID.

### Purge CDN service content

Use the same client to remove files from the CDN cache:

```ruby
response = client.post("cdns/123/purge", purge_paths: ["/images/image1.jpg", "/images/image2.jpg"])
```

## Error handling

The client raises an exception if the request fails. API errors include the error message, HTTP status code and JSON response body, if available.

```ruby
begin
  puts client.get("cdns/123")
rescue CDNsun::ApiError => e
  warn "HTTP #{e.status}: #{e.message}"
rescue StandardError => e
  warn e.message
end
```

## API documentation

[CDNsun CDN API documentation](https://cdnsun.com/knowledgebase/api/documentation)
