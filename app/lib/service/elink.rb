# E-Link: pass an incoming OpenURL through to the configured link resolver
# (EBSCO Full Text Finder or ProQuest), with Valet authentication and ineligible handling.
module Service
  class Elink < Service::Base
    def build_service_url(params, _bib_record, _current_user)
      # The appropriate vendor_endpoint - EBSCO or ProQuest - will be configured in app_config.yml
      vendor_endpoint = @service_config[:vendor_endpoint]
      Rails.logger.debug "E-Link vendor_endpoint=#{vendor_endpoint}"

      # LIBSYS-7673 - Pass the incoming query string through exactly as received.
      # Do NOT rebuild it from params: Rails keeps only the LAST value of a repeated key,
      # and OpenURLs repeat keys.  WorldCat sends both
      #   rft_id=info:oclcnum/NNN  and  rft_id=urn:ISBN:NNN
      # so params.to_query silently dropped the OCLC number (and re-sorted all keys).
      query_string = raw_query_string
      if query_string.nil?
        # Fallback, only if the controller didn't supply the raw query string
        params.delete('controller')
        params.delete('action')
        params.permit!
        query_string = params.to_query
      end

      # Drop exact duplicate key=value pairs.  WorldCat repeats some identical pairs
      # (e.g. rft.genre=book twice), and FTF joins repeats with commas ("book,book")
      # Repeated keys with DIFFERENT values (e.g. the two rft_id values) are kept.
      query_string = query_string.split('&').uniq.join('&')
      Rails.logger.debug "E-Link query_string=#{query_string}"

      service_url = vendor_endpoint.to_s
      service_url += "?#{query_string}" if query_string.present?
      Rails.logger.debug "E-Link service_url=#{service_url}"

      return service_url
    end
  end
end
