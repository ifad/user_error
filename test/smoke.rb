# Boot a minimal Rails 8.1 app, wire user_error as the exceptions_app, and drive
# its controller the way Rails does on a real exception. No DB server, no asset
# pipeline (views are plain ERB). Exits non-zero on the first failure. This is
# the gem's first automated check on Ruby 4 / Rails 8.1.
$stdout.sync = true
require 'logger'
require 'rails'
require 'action_controller/railtie'
require 'action_view/railtie'

# The gem's controller subclasses ::ApplicationController — define it before the
# engine's controller is autoloaded (host apps always provide one).
class ApplicationController < ActionController::Base; end

require 'user_error'

$failed = false
def check(label)
  yield
  puts "[ok] #{label}"
rescue => e
  puts "[FAIL] #{label}: #{e.class}: #{e.message}"
  puts e.backtrace.first(5).map { |l| "      #{l}" }
  $failed = true
end

class SmokeApp < Rails::Application
  config.eager_load = false
  config.secret_key_base = 'x' * 40
  config.logger = Logger.new(IO::NULL)
  config.hosts.clear if config.respond_to?(:hosts)
end
Rails.application.initialize!

puts "stack: ruby #{RUBY_VERSION} / Rails #{Rails::VERSION::STRING}"

# Build the env Rails hands to config.exceptions_app for a raised exception.
def exception_env(accept, exception, uri = '/boom')
  Rack::MockRequest.env_for(uri,
    'HTTP_ACCEPT'               => accept,
    'action_dispatch.exception' => exception,
    'action_dispatch.show_exceptions' => :all)
end

# 404-mapped (AbstractController::ActionNotFound is in the default rescue table)
not_found = AbstractController::ActionNotFound.new('nope')
# 500-mapped (anything not in the table falls through to internal_server_error)
boom = StandardError.new('kaboom')

app = Rails.application.config.exceptions_app

# 1. HTML 404 renders the bundled 404 view with the right status
check "html 404 renders the 404 view" do
  status, _h, body = app.call(exception_env('text/html', not_found))
  content = +''; body.each { |p| content << p }
  raise "status #{status}" unless status == 404
  raise "missing copy: #{content[0,120].inspect}" unless content.include?('could not be found')
end

# 2. JSON error body carries name + status
check "json error renders structured body" do
  status, _h, body = app.call(exception_env('application/json', boom))
  content = +''; body.each { |p| content << p }
  json = JSON.parse(content)
  raise "status #{status}" unless status == 500
  raise "bad json: #{content.inspect}" unless json['error']['status'] == 500
end

# 3. XML error body
check "xml error renders structured body" do
  status, _h, body = app.call(exception_env('application/xml', boom))
  content = +''; body.each { |p| content << p }
  raise "status #{status}" unless status == 500
  raise "no <error>: #{content[0,120].inspect}" unless content.include?('<error')
end

# 4. THE upgrade fix: format.all used `render nothing: true` (removed Rails 5.1),
#    now `head @status_code`. A non-html/json/xml format must yield an empty body
#    with the status set — this is the line the upgrade changed.
check "unhandled format returns head (empty body, status set)" do
  status, _h, body = app.call(exception_env('text/csv', boom))
  content = +''; body.each { |p| content << p }
  raise "status #{status}" unless status == 500
  raise "expected empty body, got #{content.inspect}" unless content.strip.empty?
end

if $failed
  puts "\nSMOKE FAILED"
  exit 1
else
  puts "\nSMOKE OK — user_error renders + heads on Ruby #{RUBY_VERSION} / " \
       "Rails #{Rails::VERSION::STRING}"
end
