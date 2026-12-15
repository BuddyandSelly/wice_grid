describe Wice::Columns do
  describe '.get_view_column_processor' do
    it 'returns the processor of a column type' do
      expect(described_class.get_view_column_processor(:string))
        .to be Wice::Columns::ViewColumnString
    end

    it 'falls back to the plain column' do
      expect(described_class.get_view_column_processor(:no_such_type))
        .to be Wice::Columns::ViewColumn
    end
  end

  describe '.get_conditions_generator_column_processor' do
    it 'returns the processor of a column type' do
      expect(described_class.get_conditions_generator_column_processor(:string))
        .to be Wice::Columns::ConditionsGeneratorColumnString
    end

    it 'accepts the column type as a string' do
      expect(described_class.get_conditions_generator_column_processor('string'))
        .to be Wice::Columns::ConditionsGeneratorColumnString
    end

    it 'complains about a column type it has no processor for' do
      expect { described_class.get_conditions_generator_column_processor(:no_such_type) }
        .to raise_error(/Could not find conditions generator processor/)
    end
  end

  describe 'additional column processors' do
    # The processor tables are class level state, so they are rebuilt from the
    # configuration after every example.
    after { described_class.load_column_processors }

    def load_with(processors)
      Wice::Defaults.const_set(:ADDITIONAL_COLUMN_PROCESSORS, processors)
      described_class.load_column_processors
    ensure
      Wice::Defaults.send(:remove_const, :ADDITIONAL_COLUMN_PROCESSORS)
    end

    it 'registers a processor pair from the configuration' do
      load_with(shouty: %w[ShoutyViewColumn ShoutyConditionsGenerator])

      expect(described_class.get_view_column_processor(:shouty)).to be ShoutyViewColumn
      expect(described_class.get_conditions_generator_column_processor(:shouty))
        .to be ShoutyConditionsGenerator
    end

    it 'requires the key to be a symbol' do
      expect { load_with('shouty' => %w[ShoutyViewColumn ShoutyConditionsGenerator]) }
        .to raise_error(/should be a Symbol/)
    end

    it 'refuses to overwrite a column type of the grid' do
      expect { load_with(string: %w[ShoutyViewColumn ShoutyConditionsGenerator]) }
        .to raise_error(/overwriting existing columns is forbidden/)
    end

    it 'requires a pair of processors' do
      expect { load_with(shouty: ['ShoutyViewColumn']) }
        .to raise_error(/should be a a 2-element array/)
    end

    it 'requires the classes to exist' do
      expect { load_with(shouty: %w[NoSuchClass ShoutyConditionsGenerator]) }
        .to raise_error(/Class NoSuchClass is not defined/)
    end

    it 'requires the view processor to be a ViewColumn' do
      expect { load_with(shouty: %w[String ShoutyConditionsGenerator]) }
        .to raise_error(/should be inherited from Wice::Columns::ViewColumn/)
    end

    it 'requires the conditions generator to be a ConditionsGeneratorColumn' do
      expect { load_with(shouty: %w[ShoutyViewColumn String]) }
        .to raise_error(/should be inherited from Wice::Columns::ConditionsGeneratorColumn/)
    end
  end

  # ViewColumn is the base class of all column processors, and the column used
  # for a column declaration without an attribute.
  describe described_class::ViewColumn do
    let(:column) { described_class.new(->(dummy) { dummy.name }, options, grid, 'dummies', true, nil, view) }
    let(:options) { {} }

    it 'has no filter' do
      expect(column.filter_shown?).to be_falsey
      expect(column.filter_shown_in_main_table?).to be_falsey
    end

    it 'has no auto reloading inputs' do
      expect(column.has_auto_reloading_input?).to be false
      expect(column.auto_reloading_input_with_negation_checkbox?).to be false
      expect(column.has_auto_reloading_select?).to be false
      expect(column.has_auto_reloading_calendar?).to be false
    end

    it 'can host the filter icons' do
      expect(column.capable_of_hosting_filter_related_icons?).to be true
    end

    it 'cannot host them when it has a name' do
      expect(described_class.new(nil, { name: 'Name' }, grid, 'dummies', true, nil, view))
        .not_to be_capable_of_hosting_filter_related_icons
    end

    it 'has no filter declaration' do
      expect(column.yield_declaration).to be_nil
    end

    it 'leaves the filter to the processors' do
      expect(column.render_filter_internal({})).to eq '<!-- implement me! -->'
    end

    it 'is not detached' do
      expect(column.detachness).to eq 'false'
    end

    describe 'the css classes of a cell' do
      it 'has none by default' do
        expect(column.css_class).to eq ''
      end

      it 'takes the first class it is given' do
        column.add_css_class('first')

        expect(column.css_class).to eq 'first'
      end

      it 'appends further classes' do
        column.add_css_class('first')
        column.add_css_class('second')

        expect(column.css_class).to eq 'first second'
      end

      it 'appends to an empty class' do
        column.html = { class: +'' }
        column.add_css_class('first')

        expect(column.css_class).to eq 'first'
      end
    end

    describe 'the name of a filter parameter' do
      let(:options) { { attribute: 'name' } }

      it 'is derived from the grid, the column and the value' do
        query, without_equals, parameter_name, dom_id = column.form_parameter_name_id_and_query('')

        expect(query).to eq 'g%5Bf%5D%5Bname%5D='
        expect(without_equals).to eq 'g%5Bf%5D%5Bname%5D'
        expect(parameter_name).to eq 'g[f][name]'
        expect(dom_id).to eq 'g_f_name'
      end

      it 'unescapes a template into a name' do
        expect(column.send(:name_out_of_template, 'g%5Bf%5D%5Bname%5D=')).to eq 'g[f][name]'
      end

    end
  end

  describe described_class::ConditionsGeneratorColumn do
    it 'leaves the conditions to the processors' do
      expect { described_class.new(nil).generate_conditions(nil, {}) }
        .to raise_error(/implement me/)
    end
  end
end
