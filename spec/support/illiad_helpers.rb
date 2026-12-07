# Helpers for specs of the Valet-to-ILLiad hand-off.
#
# Valet sends patrons to ILLiad by redirecting to
#   <ezproxy login url>?url=<illiad url>?<form field params>
# These helpers check that wrapping and return the form field params as a Hash,
# so specs can test individual fields instead of matching one long URL string.
module IlliadHelpers
  EZPROXY_LOGIN_URL = 'https://ezproxy.cul.columbia.edu/login'.freeze
  ILLIAD_URL        = 'https://columbia.illiad.oclc.org/illiad/zcu/illiad.dll'.freeze
  ILLIAD_PREFIX     = "#{EZPROXY_LOGIN_URL}?url=#{ILLIAD_URL}?".freeze

  # Every field a Paging redirect passes to ILLiad's Pick-Up form (GenericRequestPDD)
  def paging_fields
    %w[Action CallNumber CitedIn ESPNumber Form ISSN ItemInfo2 ItemInfo4 ItemNumber
       LoanAuthor LoanDate LoanEdition LoanPlace LoanPublisher LoanTitle Location
       Notes SpecIns Value]
  end

  # The ILLiad form fields carried by a redirect response, decoded.
  def illiad_redirect_params(response)
    expect(response).to have_http_status(:redirect)
    location = response.location
    expect(location).to start_with(ILLIAD_PREFIX)
    Rack::Utils.parse_query(location.delete_prefix(ILLIAD_PREFIX))
  end
end

RSpec.configure do |config|
  config.include IlliadHelpers, type: :request
end
