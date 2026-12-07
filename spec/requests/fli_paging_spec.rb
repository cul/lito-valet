# Uses live CLIO records, so CLIO/Solr must be reachable.
RSpec.describe 'FLI Paging' do
  it 'redirects SAC patron to ezproxy/illiad' do
    user = FactoryBot.create(:happyuser)
    user.affils = ['LIB_clio-EnhancedUndergraduate']
    sign_in user

    get fli_paging_path('2049141')

    params = illiad_redirect_params(response)
    expect(params.keys).to match_array(paging_fields)
    expect(params).to include(
      'Action'        => '10',
      'Form'          => '20',
      'Value'         => 'GenericRequestPDD',
      'CitedIn'       => 'CLIO_OPAC-PAGING',
      'CallNumber'    => 'E443 .H37 1997',
      'ESPNumber'     => '36417797',
      'ISSN'          => '9780195089837',
      'ItemInfo2'     => '123456789',
      'ItemInfo4'     => 'EnhancedUndergraduate',
      'ItemNumber'    => '2049141',
      'LoanAuthor'    => 'Hartman, Saidiya V.',
      'LoanDate'      => '1997.',
      'LoanEdition'   => '',
      'LoanPlace'     => 'New York',
      'LoanPublisher' => 'Oxford University Press',
      'LoanTitle'     => 'Scenes of subjection : terror, slavery, and self-making in nineteenth-century America',
      'Notes'         => 'http://clio.columbia.edu/catalog/2049141'
    )
  end

  it 'redirects to REG patron to failure page' do
    sign_in FactoryBot.create(:happyuser)
    get fli_paging_path('123')
    expect(response).to redirect_to(APP_CONFIG[:fli_paging][:ineligible_url])
  end

  it 'redirects blocked patron to failure page' do
    sign_in FactoryBot.create(:blockeduser)
    get fli_paging_path('123')
    expect(response).to redirect_to(APP_CONFIG[:fli_paging][:ineligible_url])
  end

  it 'fails for non-FLI material' do
    user = FactoryBot.create(:happyuser)
    user.affils = ['LIB_clio-EnhancedUndergraduate']
    sign_in user
    get fli_paging_path('123')
    expect(response.body).to include('This record has no FLI Partnership holdings')
  end
end
