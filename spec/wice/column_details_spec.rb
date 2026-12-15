describe 'the details of the column processors' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
    Dummy.create!(name: nil, age: nil)
  end

  describe 'an action column' do
    it 'renders no name without the select all buttons' do
      html = render_grid(grid) do |g|
        g.action_column(select_all_buttons: false)
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).not_to include('select-all')
    end

    it 'renders icons instead of a checkbox' do
      html = render_grid(grid) do |g|
        g.action_column(select_all_buttons: true, html_check_box: false)
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      end

      expect(html).to include('fa-check-square-o')
      expect(html).not_to include('wg-select-all')
    end
  end

  describe 'a dropdown filter' do
    def dropdown_names(value)
      grid_names(params: filter_params(name: value)) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto) { |dummy| dummy.name }
      end
    end

    it 'matches several special values at once' do
      expect(dropdown_names(['null', 'not null'])).to eq ['Alice', nil]
    end

    it 'combines special values with normal ones' do
      expect(dropdown_names(['Alice', 'null', 'not null'])).to eq ['Alice', nil]
    end
  end

  describe 'a string filter with a negation checkbox' do
    it 'labels the checkbox when the configuration has a label' do
      stub_const('Wice::Defaults::NEGATION_CHECKBOX_LABEL', 'not')

      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', negation: true) { |dummy| dummy.name }
      end

      expect(html).to include('not')
    end
  end

  describe 'an integer filter' do
    it 'ignores an empty filter' do
      names = grid_names(params: filter_params(age: {})) do |g|
        g.column(name: 'Age', attribute: 'age') { |dummy| dummy.name }
      end

      expect(names).to eq ['Alice', nil]
    end

    it 'takes a value that cannot be given a separator' do
      expect(Wice::Columns::ConditionsGeneratorColumnInteger.get_value(30)).to eq 30.0
    end
  end

  describe 'the plain column' do
    let(:column) do
      Wice::Columns::ViewColumn.new(nil, {}, grid, 'dummies', true, nil, view)
    end

    it 'knows the configuration of the view' do
      expect(column.config).to be view.config
    end

    it 'knows the controller of the view' do
      expect(column.controller).to be view.controller
    end
  end

  describe 'the column processors of the gem' do
    # The index and the processor tables are class level state, so both are
    # restored after every example.
    after { Wice::Columns.load_column_processors }

    def load_with_index(index)
      original = Wice::Columns::COLUMN_PROCESSOR_INDEX
      Wice::Columns.send(:remove_const, :COLUMN_PROCESSOR_INDEX)
      Wice::Columns.const_set(:COLUMN_PROCESSOR_INDEX, index)
      Wice::Columns.load_column_processors
    ensure
      Wice::Columns.send(:remove_const, :COLUMN_PROCESSOR_INDEX)
      Wice::Columns.const_set(:COLUMN_PROCESSOR_INDEX, original)
    end

    it 'complains about a column file that does not exist' do
      expect { load_with_index(nonexistent: 'no_such_column') }.to raise_error(LoadError)
    end

    it 'complains about a column file that defines no processor' do
      expect { load_with_index(nonexistent: 'column_processor_index') }
        .to raise_error(RuntimeError, /is expected to define ViewColumnProcessorIndex/)
    end
  end
end
