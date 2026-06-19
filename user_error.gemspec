$:.push File.expand_path("../lib", __FILE__)

# Maintain your gem's version:
require "user_error/version"

# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "user_error"
  s.version     = UserError::VERSION
  s.authors     = ["Lleir Borras Metje", "Marcello Barnaba"]
  s.email       = ["l.borrasmetje@ifad.org", "vjt@openssl.it"]

  s.description = %q{Display better errors on rails apps with bootstrap}
  s.summary     = %q{Users always make mistakes ad we have to explain them in a better way what did they do wrong.}
  s.homepage    = "http://github.com/ifad"
  s.license     = "MIT"

  s.files       = `git ls-files`.split("\n")
  s.test_files  = Dir["spec/**/*"]

  # No upper cap: tested through Rails 8.1 / Ruby 4.0.5 (see test/smoke.rb, CI).
  # Consumers span Ruby 2.x (pre-upgrade) through 4.0; no required_ruby_version.
  s.add_dependency "rails", ">= 3.2.0"

  # The specs boot a minimal Rails app and drive the exceptions_app directly
  # (see spec/spec_helper.rb), so no rspec-rails / capybara / DB are needed.
  s.add_development_dependency "rspec"
  s.add_development_dependency "rake"
end
