# These request specs use live CLIO records, so CLIO/Solr must be reachable.
# The rules for ItemNumber / SpecIns / Location are also unit-tested,
# without CLIO, in spec/lib/oclc_illiad_spec.rb.
RSpec.describe 'Campus Paging' do
  it 'redirects to ezproxy/illiad with the Pick-Up form fields' do
    sign_in FactoryBot.create(:happyuser)
    get campus_paging_path('123')

    params = illiad_redirect_params(response)
    expect(params.keys).to match_array(paging_fields)
    expect(params).to include(
      'Action'        => '10',
      'Form'          => '20',
      'Value'         => 'GenericRequestPDD',
      'CitedIn'       => 'CLIO_OPAC-PAGING',
      'CallNumber'    => 'PG7178.O45 P5',
      'ESPNumber'     => '3777209',
      'ISSN'          => '',
      'ItemInfo2'     => '123456789',
      'ItemInfo4'     => 'Undergraduate',
      'ItemNumber'    => '123',
      'LoanAuthor'    => 'Sokorski, Włodzimierz',
      'LoanDate'      => '1976.',
      'LoanEdition'   => 'Wyd. 1.',
      'LoanPlace'     => 'Warszawa',
      'LoanPublisher' => 'Państwowy Instytut Wydawniczy',
      'LoanTitle'     => 'Piotr',
      'Notes'         => 'http://clio.columbia.edu/catalog/123'
    )
  end

  # Examples from the Delivery Services request (bib ID to ItemNumber,
  # barcode to SpecIns, location to Location)
  it 'single holding, single item: bib ID, barcode and location (413898)' do
    sign_in FactoryBot.create(:happyuser)
    get campus_paging_path('413898')

    params = illiad_redirect_params(response)
    expect(params).to include('ItemNumber' => '413898', 'SpecIns' => '0071127496', 'Location' => 'Milstein [Butler] (mil)')
  end

  it 'single holding, several items: bib ID and location, no barcode (2090031)' do
    sign_in FactoryBot.create(:happyuser)
    get campus_paging_path('2090031')

    params = illiad_redirect_params(response)
    expect(params).to include('ItemNumber' => '2090031', 'SpecIns' => '', 'Location' => 'Milstein [Butler] (mil)')
  end

  it 'redirects blocked patron to failure page' do
    sign_in FactoryBot.create(:blockeduser)
    get campus_paging_path('123')
    expect(response).to redirect_to(APP_CONFIG[:campus_paging][:ineligible_url])
  end
end
