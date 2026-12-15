describe 'the filters of a grid' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30, rating: 1.5, active: true)
    Dummy.create!(name: 'Bob', age: 40, rating: 2.5, active: false)
    Dummy.create!(name: nil, age: nil, rating: nil, active: nil)
  end

  describe 'reloading the grid automatically' do
    it 'marks a string filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', auto_reload: true) { |dummy| dummy.name }
      end

      expect(html).to include('auto-reload')
    end

    it 'marks a string filter with a negation checkbox' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', auto_reload: true, negation: true) { |dummy| dummy.name }
      end

      expect(html).to include('negation-checkbox')
      expect(html).to include('auto-reload')
    end

    it 'marks an integer filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Age', attribute: 'age', auto_reload: true) { |dummy| dummy.age }
      end

      expect(html).to include('auto-reload')
    end

    it 'marks a range filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Age', attribute: 'age', filter_type: :range, auto_reload: true) { |dummy| dummy.age }
      end

      expect(html).to include('auto-reload')
    end

    it 'marks a dropdown filter' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto, auto_reload: true) { |dummy| dummy.name }
      end

      expect(html).to include('auto-reload')
    end

    it 'marks an html5 datepicker' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on', filter_type: :html5_datepicker,
                 auto_reload: true) { |dummy| dummy.born_on }
      end

      expect(html).to include('auto-reload')
    end

    it 'marks a jquery datepicker' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on', auto_reload: true) { |dummy| dummy.born_on }
      end

      expect(html).to include('data-close-calendar-event-name')
    end

    it 'marks a bootstrap datepicker' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on', filter_type: :bootstrap_datepicker,
                 auto_reload: true) { |dummy| dummy.born_on }
      end

      expect(html).to include('data-close-calendar-event-name')
    end
  end

  describe 'a dropdown filter' do
    def dropdown_names(value, custom_filter: :auto)
      grid_names(params: filter_params(name: value)) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: custom_filter) { |dummy| dummy.name }
      end
    end

    it 'ignores an empty selection' do
      expect(dropdown_names([''])).to eq ['Alice', 'Bob', nil]
    end

    it 'matches one selected value' do
      expect(dropdown_names(['Alice'])).to eq %w[Alice]
    end

    it 'matches several selected values' do
      expect(dropdown_names(%w[Alice Bob])).to eq %w[Alice Bob]
    end

    it 'matches records without a value' do
      expect(dropdown_names(['null'])).to eq [nil]
    end

    it 'matches records with any value' do
      expect(dropdown_names(['not null'])).to eq %w[Alice Bob]
    end

    it 'combines a value with records without a value' do
      expect(dropdown_names(%w[Alice null])).to eq ['Alice', nil]
    end

    it 'renders a single selection dropdown' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name', attribute: 'name', custom_filter: :auto,
                 allow_multiple_selection: false) { |dummy| dummy.name }
      end

      expect(html).not_to include('multiple="multiple"')
    end
  end

  describe 'a range filter' do
    def range_names(value)
      grid_names(params: filter_params(age: value)) do |g|
        g.column(name: 'Age', attribute: 'age', filter_type: :range) { |dummy| dummy.age }
      end
    end

    it 'matches from a value' do
      expect(range_names(fr: '35')).to eq %w[Bob]
    end

    it 'matches up to a value' do
      expect(range_names(to: '35')).to eq %w[Alice]
    end

    it 'ignores a value that is not a number' do
      expect(range_names(fr: 'thirty')).to eq ['Alice', 'Bob', nil]
    end

    it 'ignores an upper bound that is not a number' do
      expect(range_names(fr: '35', to: 'forty')).to eq %w[Bob]
    end

    it 'logs and ignores parameters it cannot use' do
      expect(Wice).to receive(:log).with(/invalid parameters for the grid integer filter/)

      expect(range_names('35')).to eq ['Alice', 'Bob', nil]
    end
  end

  describe 'an integer filter' do
    it 'understands the decimal separator of the locale' do
      allow(I18n).to receive(:t!).with('number.format.separator').and_return(',')

      names = grid_names(params: filter_params(rating: { eq: '2,5' })) do |g|
        g.column(name: 'Rating', attribute: 'rating') { |dummy| dummy.rating }
      end

      expect(names).to eq %w[Bob]
    end
  end

  describe 'a boolean filter' do
    def boolean_names(value)
      grid_names(params: filter_params(active: value)) do |g|
        g.column(name: 'Active', attribute: 'active') { |dummy| dummy.active }
      end
    end

    it 'matches true' do
      expect(boolean_names(['t'])).to eq %w[Alice]
    end

    # false also matches records without a value, see
    # ConditionsGeneratorColumnBoolean
    it 'matches false and no value' do
      expect(boolean_names(['f'])).to eq ['Bob', nil]
    end

    it 'logs and ignores parameters it cannot use' do
      expect(Wice).to receive(:log).with(/invalid parameters for the grid boolean filter/)

      expect(boolean_names('t')).to eq ['Alice', 'Bob', nil]
    end

    it 'ignores an empty selection' do
      expect(boolean_names([''])).to eq ['Alice', 'Bob', nil]
    end
  end

  describe 'a filter of a column of another table' do
    before do
      group = Group.create!(name: 'Reds')
      Dummy.where(name: 'Alice').update_all(group_id: group.id)
    end

    it 'filters by the associated attribute' do
      names = grid_names(params: { g: { f: { 'groups.name' => 'Red' } } }, include: :group) do |g|
        g.column(name: 'Group', attribute: 'name', assoc: :group) { |dummy| dummy.group&.name }
      end

      expect(names).to eq %w[Alice]
    end
  end
end
