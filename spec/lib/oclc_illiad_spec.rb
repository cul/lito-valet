# spec/lib/oclc_illiad_spec.rb
#
# Unit specs for Oclc::Illiad - the parameters Valet hands to ILLiad forms.
#
# Bib records here are built in memory from MARC, so these specs don't depend on
# CLIO/Solr being reachable or on any live record staying unchanged.
# The two main records are cut-down copies of CLIO's MARC for:
#   413898  Chronicles of the Crusades - single holding, single item
#   2090031 A history of the Crusades  - single holding, three items (v.1-3)

require 'rails_helper'

RSpec.describe Oclc::Illiad do
  before do
    # ClioRecord.new looks up table-of-contents links over the network
    allow(Columbia::Web).to receive(:get_bib_toc_links).and_return({})
  end

  # --- MARC building helpers -------------------------------------------------

  def holding_852(mfhd_id, display, code, call_number)
    MARC::DataField.new('852', ' ', ' ', ['0', mfhd_id], ['a', display], ['b', code], ['h', call_number])
  end

  def item_876(mfhd_id, item_id, barcode, enum = nil)
    subfields = [['0', mfhd_id]]
    subfields << ['3', enum] if enum
    subfields << ['a', item_id]
    subfields << ['p', barcode] if barcode
    MARC::DataField.new('876', ' ', ' ', *subfields)
  end

  # A bib with the given holdings (852s) and items (876s)
  def build_record(bib_id, title, holdings: [], items: [])
    marc = MARC::Record.new
    marc << MARC::ControlField.new('001', bib_id)
    marc << MARC::DataField.new('020', ' ', ' ', ['a', '0880290358'])
    marc << MARC::DataField.new('035', ' ', ' ', ['a', '(OCoLC)221462178'])
    marc << MARC::DataField.new('100', '1', ' ', ['a', 'Shaw, Margaret R. B.'])
    marc << MARC::DataField.new('245', '1', '0', ['a', title])
    marc << MARC::DataField.new('260', ' ', ' ', ['a', 'New York :'], ['b', 'Dorset Press,'], ['c', '1985.'])
    holdings.each { |field| marc << field }
    items.each { |field| marc << field }
    ClioRecord.new(marc)
  end

  let(:mfhd_1) { '09cc8261-13be-53fe-bd24-53a6726d4475' }
  let(:mfhd_2) { '54af50e3-05f8-5434-92ea-00286e6d281b' }

  # 413898 - one holding, one item
  let(:single_volume) do
    build_record('413898', 'Chronicles of the Crusades /',
                 holdings: [holding_852(mfhd_1, 'Milstein [Butler]', 'mil', 'D151 .S42 1985')],
                 items:    [item_876(mfhd_1, '14077866-bbf4-5dd0-8954-33ec53e957c2', '0071127496')])
  end

  # 2090031 - one holding, three items
  let(:multi_volume) do
    build_record('2090031', 'A history of the Crusades /',
                 holdings: [holding_852(mfhd_2, 'Milstein [Butler]', 'mil', 'D157 .R8 1978')],
                 items:    [item_876(mfhd_2, '3fb329b2-fb73-59b1-9349-865eb0a8c8b2', '0053075412', 'v.1'),
                            item_876(mfhd_2, '89c4f7ae-8ae4-5c59-9cb8-d7eba36a379d', '0053075234', 'v.2'),
                            item_876(mfhd_2, '5a55f968-1550-5d30-a65d-522f0778e57d', '0053075293', 'v.3')])
  end

  # --- get_paging_params -----------------------------------------------------

  describe '.get_paging_params' do
    it 'single holding, single item: bib ID, barcode and location' do
      params = described_class.get_paging_params(single_volume)
      expect(params['ItemNumber']).to eq '413898'
      expect(params['SpecIns']).to eq '0071127496'
      expect(params['Location']).to eq 'Milstein [Butler] (mil)'
    end

    it 'single holding, several items: bib ID and location, no barcode' do
      params = described_class.get_paging_params(multi_volume)
      expect(params['ItemNumber']).to eq '2090031'
      expect(params['SpecIns']).to eq ''
      expect(params['Location']).to eq 'Milstein [Butler] (mil)'
    end

    it 'several holdings: no location, but the barcode if the record has only one' do
      record = build_record('999001', 'Two holdings',
                            holdings: [holding_852(mfhd_1, 'Milstein [Butler]', 'mil', 'A1'),
                                       holding_852(mfhd_2, 'Offsite', 'off,glx', 'A1')],
                            items:    [item_876(mfhd_1, 'item-1', '0071127496')])
      params = described_class.get_paging_params(record)
      expect(params['ItemNumber']).to eq '999001'
      expect(params['SpecIns']).to eq '0071127496'
      expect(params['Location']).to eq ''
    end

    it 'no holdings: bib ID only' do
      params = described_class.get_paging_params(build_record('999002', 'No holdings'))
      expect(params['ItemNumber']).to eq '999002'
      expect(params['SpecIns']).to eq ''
      expect(params['Location']).to eq ''
    end

    it 'single holding with no items: bib ID and location, no barcode' do
      record = build_record('999003', 'No items',
                            holdings: [holding_852(mfhd_1, 'Milstein [Butler]', 'mil', 'A1')])
      params = described_class.get_paging_params(record)
      expect(params['SpecIns']).to eq ''
      expect(params['Location']).to eq 'Milstein [Butler] (mil)'
    end

    it 'single item without a barcode: blank barcode' do
      record = build_record('999004', 'No barcode',
                            holdings: [holding_852(mfhd_1, 'Milstein [Butler]', 'mil', 'A1')],
                            items:    [item_876(mfhd_1, 'item-1', nil)])
      expect(described_class.get_paging_params(record)['SpecIns'].to_s).to eq ''
    end

    it 'still passes the bibliographic details' do
      params = described_class.get_paging_params(single_volume)
      expect(params['LoanTitle']).to eq 'Chronicles of the Crusades'
      expect(params['LoanAuthor']).to eq 'Shaw, Margaret R. B.'
      expect(params['ESPNumber']).to eq '221462178'
      expect(params['LoanPlace']).to eq 'New York'
      expect(params['LoanPublisher']).to eq 'Dorset Press'
      expect(params['LoanDate']).to eq '1985.'
    end

  end

  # --- get_default_params ----------------------------------------------------

  describe '.get_default_params' do
    let(:user) { double('user', barcode: '123456789', patron_groups: %w[Undergraduate Officer]) }

    it 'passes patron barcode and patron groups' do
      params = described_class.get_default_params(user)
      expect(params['ItemInfo2']).to eq '123456789'
      expect(params['ItemInfo4']).to eq 'Undergraduate,Officer'
      expect(params).not_to have_key('Notes')
    end

    it 'passes the CLIO link in Notes when there is a bib record' do
      params = described_class.get_default_params(user, single_volume)
      expect(params['Notes']).to eq 'http://clio.columbia.edu/catalog/413898'
    end
  end

  # --- clean_hash_values -----------------------------------------------------

  describe '.clean_hash_values' do
    it 'removes characters that ILLiad chokes on, and leaves nil values alone' do
      params = { 'LoanTitle' => +'<Fish> & Chips: 100% #1', 'LoanEdition' => nil }
      described_class.clean_hash_values(params)
      expect(params['LoanTitle']).to eq 'Fish  Chips: 100 1'
      expect(params['LoanEdition']).to be_nil
    end
  end

  # --- build_full_url --------------------------------------------------------

  describe '.build_full_url' do
    it 'wraps the ILLiad URL in the EZproxy login URL, with the params encoded' do
      url = described_class.build_full_url('https://illiad.example/illiad.dll',
                                           'Action' => '10', 'LoanTitle' => 'Piotr /', 'SpecIns' => '')
      expect(url).to eq "#{APP_CONFIG[:ezproxy_login_url]}?url=" \
                        'https://illiad.example/illiad.dll?Action=10&LoanTitle=Piotr+%2F&SpecIns='
    end
  end
end
