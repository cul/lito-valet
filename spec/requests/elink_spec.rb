# spec/requests/elink_spec.rb

RSpec.describe 'E-Link' do
  it 'redirects authorized user to vendor endpoint with OpenURL params' do
    sign_in FactoryBot.create(:happyuser)

    vendor_endpoint = APP_CONFIG[:elink][:vendor_endpoint]

    get '/elink', params: { 'rft.issn' => '1234-5678', 'rft.title' => 'Test Journal' }
    expect(response).to redirect_to(/\A#{Regexp.escape(vendor_endpoint)}/)
    expect(response.location).to include('rft.issn')
    expect(response.location).to include('1234-5678')
  end

  # LIBSYS-7673 - repeated OpenURL keys must survive, in their original order
  it 'passes repeated rft_id values through unchanged' do
    sign_in FactoryBot.create(:happyuser)

    vendor_endpoint = APP_CONFIG[:elink][:vendor_endpoint]
    query = 'sid=FirstSearch%3AWorldCat&genre=book' \
            '&rft_id=info%3Aoclcnum%2F1400092267' \
            '&rft_id=urn%3AISBN%3A9781541604339'

    get "/elink?#{query}"
    expect(response.location).to eq("#{vendor_endpoint}?#{query}")
  end

  # WorldCat sends some identical pairs twice (rft.genre=book); FTF would join them as "book,book"
  it 'drops exact duplicate key=value pairs' do
    sign_in FactoryBot.create(:happyuser)

    vendor_endpoint = APP_CONFIG[:elink][:vendor_endpoint]
    get '/elink?genre=book&rft.genre=book&rft_id=info%3Aoclcnum%2F1&rft.genre=book'
    expect(response.location).to eq("#{vendor_endpoint}?genre=book&rft.genre=book&rft_id=info%3Aoclcnum%2F1")
  end
end
