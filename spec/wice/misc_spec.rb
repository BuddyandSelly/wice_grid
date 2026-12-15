describe 'Wice' do
  describe '.validate_query_model' do
    it 'requires a class method #list' do
      expect { Wice.validate_query_model(Class.new) }
        .to raise_error(Wice::WiceGridArgumentError, /there is no class method #list defined/)
    end

    it 'requires #list to take two arguments' do
      model = Class.new { def self.list(one); end }

      expect { Wice.validate_query_model(model) }
        .to raise_error(Wice::WiceGridArgumentError, /wrong arity/)
    end
  end

  describe '.get_query_store_model' do
    it 'returns the configured model' do
      expect(Wice.get_query_store_model).to be WiceGridSerializedQuery
    end

    it 'constantizes a configured name' do
      stub_const('Wice::Defaults::QUERY_STORE_MODEL', 'WiceGridSerializedQuery')

      expect(Wice.get_query_store_model).to be WiceGridSerializedQuery
    end

    it 'rejects anything that is not a class' do
      stub_const('Wice::Defaults::QUERY_STORE_MODEL', 42)

      expect { Wice.get_query_store_model }
        .to raise_error(Wice::WiceGridArgumentError, /must be an ActiveRecord class/)
    end
  end

  describe '.get_string_matching_operators' do
    it 'returns the default operator' do
      expect(Wice.get_string_matching_operators(Dummy)).to eq 'LIKE'
    end

    it 'returns the operator configured for the adapter of the model' do
      adapter = Dummy.connection.class.to_s
      stub_const('Wice::Defaults::STRING_MATCHING_OPERATORS', adapter => 'CI_LIKE')

      expect(Wice.get_string_matching_operators(Dummy)).to eq 'CI_LIKE'
    end

    it 'matches case insensitively with CI_LIKE' do
      adapter = Dummy.connection.class.to_s
      stub_const('Wice::Defaults::STRING_MATCHING_OPERATORS', adapter => 'CI_LIKE')
      Dummy.delete_all
      Dummy.create!(name: 'Alice')

      expect(grid_names(params: filter_params(name: 'ALI'))).to eq %w[Alice]
    end
  end

  describe '.deprecated_call' do
    it 'renames an option and warns about it' do
      opts = { old: 1 }

      expect { Wice.deprecated_call(:old, :new, opts) }
        .to output(/deprecated/).to_stderr_from_any_process

      expect(opts).to eq(new: 1)
    end

    it 'does nothing when the new option is given' do
      opts = { old: 1, new: 2 }

      Wice.deprecated_call(:old, :new, opts)

      expect(opts).to eq(old: 1, new: 2)
    end
  end

  describe Wice::ConfigurationProvider do
    it 'reads a constant of the configuration' do
      expect(described_class.value_for(:PER_PAGE)).to eq 20
    end

    it 'complains about a missing constant' do
      expect { described_class.value_for(:NO_SUCH_CONSTANT) }
        .to raise_error(Wice::WiceGridMissingConfigurationConstantException, /Could not find constant/)
    end

    it 'returns nothing for a missing constant when it is not strict' do
      expect(described_class.value_for(:NO_SUCH_CONSTANT, strict: false)).to be_nil
    end
  end

  describe Wice::NlMessage do
    it 'translates a message of the grid' do
      expect(described_class['show_all_records_label']).to be_a(String)
    end
  end

  describe '.build_includes' do
    it 'returns the includes when there are no associations to merge' do
      expect(Wice.build_includes({ a: :b }, [])).to eq(a: :b)
    end

    it 'merges an association into the value of a hash of includes' do
      expect(Wice.build_includes({ a: :b }, [:b, :x])).to eq(a: { b: :x })
    end

    it 'keeps a hash of includes when the association is already there' do
      expect(Wice.build_includes({ a: :b }, [:a])).to eq(a: :b)
    end

    # Documenting rather than endorsing: merging into a hash of includes only
    # works when the shapes line up, and returns nothing otherwise.
    it 'returns nothing when the association does not fit the hash' do
      expect(Wice.build_includes({ a: :b }, [:x, :y])).to be_nil
    end

    it 'returns nothing when the association does not fit a nested hash' do
      expect(Wice.build_includes({ a: { b: :c } }, [:x, :y])).to be_nil
    end

    it 'returns nothing for includes of a shape it does not know' do
      expect(Wice.build_includes('a', [:x])).to be_nil
    end
  end

  describe '.params_2_datetime' do
    it 'builds a time from the parts of a rails datetime helper' do
      parts = { year: '2020', month: '3', day: '4', hour: '5', minute: '6' }

      expect(Wice::GridTools.params_2_datetime(parts)).to eq Time.zone.local(2020, 3, 4, 5, 6)
    end

    it 'returns nothing without parts' do
      expect(Wice::GridTools.params_2_datetime({})).to be_nil
    end

    it 'returns nothing when a part is missing' do
      expect(Wice::GridTools.params_2_datetime(year: '', month: '3')).to be_nil
    end
  end

  describe '.params_2_date' do
    it 'builds a date from the parts of a rails date helper' do
      expect(Wice::GridTools.params_2_date(year: '2020', month: '3', day: '4'))
        .to eq Date.new(2020, 3, 4)
    end

    it 'returns nothing without parts' do
      expect(Wice::GridTools.params_2_date({})).to be_nil
    end

    it 'returns nothing when a part is missing' do
      expect(Wice::GridTools.params_2_date(year: '2020', month: '')).to be_nil
    end
  end

  describe '.log' do
    it 'writes to the ActiveRecord logger' do
      expect(ActiveRecord::Base.logger).to receive(:info).with(/WiceGrid: hello/)

      Wice.log('hello')
    end
  end

  describe 'a grid that loads a query that does not exist' do
    it 'logs it' do
      expect(Wice).to receive(:log).with(/not found/)

      grid(params: { g: { q: 0 } })
    end
  end
end
