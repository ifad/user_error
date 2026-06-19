# Boots a minimal Rails app and wires user_error as the exceptions_app. This
# replaces the old spec/dummy fixture (a Rails 3/4-era app that couldn't boot on
# modern Rails), so the suite runs unchanged on Rails 6.1 through 8.1 and Ruby
# 2.7 through 4.0.5. No DB and no asset pipeline — the views are plain ERB.
ENV['RAILS_ENV'] ||= 'test'

require 'logger'
require 'rails'
require 'action_controller/railtie'
require 'action_view/railtie'
require 'active_record' # for the ActiveRecord::ActiveRecordError class (no DB)

# user_error's controller subclasses ::ApplicationController (host apps provide
# one); define it before the engine's controller is autoloaded.
class ApplicationController < ActionController::Base; end

require 'user_error'

# A consumer-defined exception, mapped to a status through the UserError DSL —
# exercises rescue_from the same way the old dummy initializer did.
module Dummy
  class Exception < StandardError; end
end

module SpecApp
  class Application < Rails::Application
    config.eager_load = false
    config.secret_key_base = 'x' * 40
    config.logger = Logger.new(IO::NULL)
    config.hosts.clear if config.respond_to?(:hosts)
  end
end
Rails.application.initialize!

# The DSL writes into Rails.application.config + ExceptionWrapper, so configure
# after the application exists.
UserError.configure do
  rescue_from 'Dummy::Exception', with: :forbidden
end

module ExceptionsAppHelper
  # Drive user_error's exceptions_app exactly as Rails does for a raised
  # exception, and return [status, body_string].
  def render_exception(exception, accept: 'text/html', uri: '/boom')
    env = Rack::MockRequest.env_for(uri,
      'HTTP_ACCEPT'                     => accept,
      'action_dispatch.exception'       => exception,
      'action_dispatch.show_exceptions' => :all)
    status, _headers, body = Rails.application.config.exceptions_app.call(env)
    content = +''
    body.each { |part| content << part }
    [status, content]
  end
end

RSpec.configure do |config|
  config.include ExceptionsAppHelper
  config.order = 'random'
end
