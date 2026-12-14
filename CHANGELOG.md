# Changelog

## 1.1.0

- Talks to Artifactory through `Net::HTTP` from Ruby's standard library. HTTParty, the only
  runtime dependency, is gone.
- A redirect raises `Artifactory::Permissions::FatalError` instead of being followed.
- Requires Ruby 3.3 or newer.

## 1.0.0

- Authenticates with an Artifactory access token (Bearer) instead of an API key.
