require 'spec_helper'
require 'json'

# user_error renders the right error page / format for a raised exception, and
# honours the rescue_from DSL mapping. Mirrors the original dummy-app feature
# spec, but drives the exceptions_app directly so it's Rails-version agnostic.
RSpec.describe 'UserError exception rendering' do
  # 404 — AbstractController::ActionNotFound is in the default rescue table.
  let(:not_found)     { AbstractController::ActionNotFound.new('nope') }
  # 500 — anything outside the rescue table falls through to internal_server_error.
  let(:server_error)  { ActiveRecord::ActiveRecordError.new('kaboom') }
  # 403 — mapped via UserError.configure { rescue_from 'Dummy::Exception', with: :forbidden }
  let(:custom_error)  { Dummy::Exception.new('no entry') }

  it 'renders the 404 page for a missing resource' do
    status, body = render_exception(not_found)
    expect(status).to eq(404)
    expect(body).to include('Not found')
  end

  it 'renders the 500 page for a server error' do
    status, body = render_exception(server_error)
    expect(status).to eq(500)
    expect(body).to include('Internal Server Error')
  end

  it 'renders a JSON error body' do
    status, body = render_exception(server_error, accept: 'application/json')
    json = JSON.parse(body)
    expect(status).to eq(500)
    expect(json['error']['name']).to eq('ActiveRecord::ActiveRecordError')
    expect(json['error']['status']).to eq(500)
  end

  it 'renders an XML error body' do
    status, body = render_exception(server_error, accept: 'application/xml')
    expect(status).to eq(500)
    expect(body).to include('<error>')
    expect(body).to include('<name>ActiveRecord::ActiveRecordError</name>')
    expect(body).to match(%r{<status[^>]*>500</status>})
  end

  it 'heads an unhandled format with an empty body' do
    status, body = render_exception(server_error, accept: 'text/csv')
    expect(status).to eq(500)
    expect(body.strip).to be_empty
  end

  it 'maps a custom exception through the rescue_from DSL' do
    status, body = render_exception(custom_error)
    expect(status).to eq(403)
    expect(body).to include('Forbidden')
  end
end
