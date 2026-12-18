# frozen_string_literal: true

RSpec.shared_examples 'successful status' do
  it 'returns successful http status code' do
    expect(response).to have_http_status(:successful)
  end
end

RSpec.shared_examples 'created status' do
  it 'returns created http status code' do
    expect(response).to have_http_status(:created)
  end
end

RSpec.shared_examples 'no_content status' do
  it 'returns no_content http status code' do
    expect(response).to have_http_status(:no_content)
  end
end

RSpec.shared_examples 'unauthorized status' do
  it 'returns unauthorized http status code' do
    expect(response).to have_http_status(:unauthorized)
  end
end

RSpec.shared_examples 'not_found status' do
  it 'returns not_found http status code' do
    expect(response).to have_http_status(:not_found)
  end

  it 'contains only the error key' do
    expect(json_response.keys).to contain_exactly('errors')
  end

  it 'has the errors key with value `not found`' do
    expect(json_response['errors']).to eq(['not found'])
  end
end

RSpec.shared_examples 'bad_request status' do
  it 'returns bad_request http status code' do
    expect(response).to have_http_status(:bad_request)
  end
end

RSpec.shared_examples 'unprocessable_entity status' do
  it 'returns unprocessable_entity http status code' do
    expect(response).to have_http_status(:unprocessable_content)
  end
end

RSpec.shared_examples 'forbidden status' do
  it 'forbidden http status code' do
    expect(response).to have_http_status(:forbidden)
  end
end
