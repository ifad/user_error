# Changelog

## 1.1.0

- Rails 8.1 / Ruby 4.0.5 support.
- `ExceptionsController#show`: replace `render nothing: true` (removed in
  Rails 5.1) with `head` for unhandled response formats.
- Drop the `bundler "~> 1.3"` development pin — it forced Bundler 1.x and
  blocked install on modern toolchains.
- Add a self-contained smoke harness (`test/smoke.rb`) and a CI matrix
  sweeping Ruby 4.0.5 → 2.7 / Rails 8.1 → 6.1.

No required Ruby/Rails upper cap: consumers span Ruby 2.x through 4.0.
