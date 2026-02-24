# frozen_string_literal: true

RSpec.shared_examples 'a JSON endpoint' do |expected_response_status|
  before do |example|
    submit_request(example.metadata)
  end

  describe 'response status' do
    it 'returns expected response status' do
      expect(response.status).to eq(expected_response_status)
    end
  end

  after do |example|
    example.metadata[:response][:content] = {
      'application/json' => {
        example: json_response(symbolize_names: true)
      }
    }
  end

  describe 'response body' do
    it 'matches the documented response schema' do
      errors = expected_response_schema.schema.fully_validate(json_response)
      expect(errors).to be_empty
    end
  end
end
