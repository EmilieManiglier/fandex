# frozen_string_literal: true

RSpec.shared_examples 'json content type' do
  it 'returns content in json' do
    expect(response.content_type).to include('application/json')
  end
end

RSpec.shared_examples 'pdf content type' do
  it 'returns a pdf content' do
    expect(response.content_type).to include('application/pdf')
  end
end
