# frozen_string_literal: true

require File.join(File.dirname(__FILE__), 'test_helper')

describe 'operating_system' do
  describe 'list' do
    before do
      @cmd = %w[os list]
      @operating_system = [{
                          id: 1,
                          release_name: 'Redhat 7',
                          family: 'Redhat',
                        }]
    end

    it 'should return a list of operating system' do
      api_expects(:operatingsystems, :index, 'List operating systems').returns(@operating_system)

      output = IndexMatcher.new([
                                  ['ID', 'RELEASE NAME', 'FAMILY'],
                                  ['1', 'Redhat 7', 'Redhat']
                                ])
      expected_result = success_result(output)

      result = run_cmd(@cmd)
      assert_cmd(expected_result, result)
    end

    it 'should run list command with defaults' do
      providers = { 'foreman' => HammerCLIForeman::Defaults.new(api_connection({}, FOREMAN_VERSION)) }
      defaults = HammerCLI::Defaults.new(
        {
          organization_id: {
            provider: 'foreman'
          },
          location_id: {
            provider: 'foreman'
          }
        }
      )
      defaults.stubs(:write_to_file).returns(true)
      defaults.stubs(:providers).returns(providers)
      api_expects(:users, :index, 'Find user').with_params(search: 'login=admin').returns(index_response([{ 'default_organization' => { 'id' => 2 } }]))
      api_expects(:users, :index, 'Find user').with_params(search: 'login=admin').returns(index_response([{ 'default_location' => { 'id' => 1 } }]))
      api_expects(:operatingsystems, :index, 'List operating systems').returns(@operating_system)

      result = run_cmd(@cmd, { use_defaults: true, defaults: defaults })
      _(result.exit_code).must_equal HammerCLI::EX_OK
    end
  end

  describe 'sync boot files' do
    it 'requests boot file synchronization for the selected medium and proxies' do
      api_expects(:operatingsystems, :sync_boot_files, 'Sync boot files').with_params(
        'id' => '7',
        'medium_id' => 10,
        'smart_proxy_ids' => ['1', '2']
      ).returns({})

      result = run_cmd(%w[os sync-boot-files --id=7 --medium-id=10 --smart-proxy-ids=1,2])

      assert_cmd(success_result("Boot file sync requested.\n"), result)
    end

    it 'resolves proxy names to IDs before requesting synchronization' do
      api_expects(:smart_proxies, :index, 'Find smart proxies').with_params(
        search: 'name = "proxy-one" or name = "proxy-two"'
      ).returns(index_response([{ 'id' => 11 }, { 'id' => 12 }]))
      api_expects(:operatingsystems, :sync_boot_files, 'Sync boot files').with_params(
        'id' => '7',
        'smart_proxy_ids' => [11, 12]
      ).returns({})

      result = run_cmd(%w[os sync-boot-files --id=7 --smart-proxies=proxy-one,proxy-two])

      assert_cmd(success_result("Boot file sync requested.\n"), result)
    end

    it 'combines proxy IDs and names when both are provided' do
      api_expects(:smart_proxies, :index, 'Find smart proxies').with_params(
        search: 'name = "proxy-two"'
      ).returns(index_response([{ 'id' => 12 }]))
      api_expects(:operatingsystems, :sync_boot_files, 'Sync boot files').with_params(
        'id' => '7',
        'smart_proxy_ids' => [11, 12]
      ).returns({})

      result = run_cmd(%w[os sync-boot-files --id=7 --smart-proxy-ids=11 --smart-proxies=proxy-two])

      assert_cmd(success_result("Boot file sync requested.\n"), result)
    end

    it 'requests boot file synchronization without optional medium or proxy IDs' do
      api_expects(:operatingsystems, :sync_boot_files, 'Sync boot files').with_params(
        'id' => '7'
      ).returns({})

      result = run_cmd(%w[os sync-boot-files --id=7])

      assert_cmd(success_result("Boot file sync requested.\n"), result)
    end
  end
end


