describe 'filtering a grid' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30, active: true, price: 10.5,
                  born_on: Date.new(1990, 1, 2), seen_at: Time.utc(2020, 3, 4, 5, 6))
    Dummy.create!(name: 'Bob', age: 40, active: false, price: 20.5,
                  born_on: Date.new(1980, 6, 7), seen_at: Time.utc(2021, 8, 9, 10, 11))
  end

  # All the columns the examples filter on, so that the grid declares a filter
  # for each of them.
  def all_columns
    lambda do |g|
      g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      g.column(name: 'Age', attribute: 'age') { |dummy| dummy.age }
      g.column(name: 'Active', attribute: 'active') { |dummy| dummy.active }
      g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.born_on }
      g.column(name: 'Seen', attribute: 'seen_at') { |dummy| dummy.seen_at }
    end
  end

  def filtered_names(filters, &block)
    grid_names({ params: filter_params(filters) }, &(block || all_columns))
  end

  def render_with_filter(filters, &block)
    view.grid(grid(params: filter_params(filters)), &(block || all_columns)).to_s
  end

  describe 'a string filter' do
    it 'matches a fragment of the value' do
      expect(filtered_names(name: 'lic')).to eq %w[Alice]
    end

    it 'ignores an empty value' do
      expect(filtered_names(name: '')).to eq %w[Alice Bob]
    end

    it 'renders the value into the filter input' do
      expect(render_with_filter(name: 'lic')).to include('value="lic"')
    end

    describe 'with a negation checkbox' do
      def negated(filters)
        filtered_names(filters) do |g|
          g.column(name: 'Name', attribute: 'name', negation: true) { |dummy| dummy.name }
        end
      end

      it 'matches everything but the fragment' do
        expect(negated(name: { v: 'lic', n: '1' })).to eq %w[Bob]
      end

      it 'matches the fragment when the checkbox is off' do
        expect(negated(name: { v: 'lic', n: '0' })).to eq %w[Alice]
      end

      it 'renders a checked checkbox' do
        html = render_with_filter(name: { v: 'lic', n: '1' }) do |g|
          g.column(name: 'Name', attribute: 'name', negation: true) { |dummy| dummy.name }
        end

        expect(html).to include('negation-checkbox')
        expect(html).to include('checked')
      end
    end

    it 'logs and ignores parameters it cannot use' do
      expect(Wice).to receive(:log).with(/invalid parameters for the grid string filter/)

      expect(filtered_names(name: %w[not a string])).to eq %w[Alice Bob]
    end
  end

  describe 'an integer filter' do
    it 'matches an exact value' do
      expect(filtered_names(age: { eq: '30' })).to eq %w[Alice]
    end

    it 'matches greater than' do
      expect(filtered_names(age: { eq: '>35' })).to eq %w[Bob]
    end

    it 'matches less than or equal' do
      expect(filtered_names(age: { eq: '<=30' })).to eq %w[Alice]
    end

    it 'ignores an unknown operator' do
      expect(filtered_names(age: { eq: '~30' })).to eq %w[Alice Bob]
    end

    it 'ignores a value that is not a number' do
      expect(filtered_names(age: { eq: 'thirty' })).to eq %w[Alice Bob]
    end

    it 'logs and ignores parameters it cannot use' do
      expect(Wice).to receive(:log).with(/invalid parameters for the grid integer filter/)

      expect(filtered_names(age: 'thirty')).to eq %w[Alice Bob]
    end
  end

  describe 'a boolean filter' do
    it 'matches true' do
      expect(filtered_names(active: ['t'])).to eq %w[Alice]
    end

    it 'matches false' do
      expect(filtered_names(active: ['f'])).to eq %w[Bob]
    end

    it 'ignores both values at once' do
      expect(filtered_names(active: %w[t f])).to eq %w[Alice Bob]
    end
  end

  describe 'a date filter' do
    it 'matches a range' do
      filters = { born_on: { fr: '1985-01-01', to: '1995-01-01' } }

      expect(filtered_names(filters)).to eq %w[Alice]
    end

    it 'matches everything from a date' do
      expect(filtered_names(born_on: { fr: '1985-01-01' })).to eq %w[Alice]
    end

    it 'matches everything up to a date' do
      expect(filtered_names(born_on: { to: '1985-01-01' })).to eq %w[Bob]
    end
  end

  describe 'a datetime filter' do
    it 'matches a range' do
      filters = { seen_at: { fr: '2020-01-01', to: '2020-12-31' } }

      expect(filtered_names(filters)).to eq %w[Alice]
    end
  end

  describe 'the grid state' do
    it 'knows that it is filtered' do
      expect(grid(params: filter_params(name: 'lic'))).to be_filtering_on
    end

    it 'knows that it is not filtered' do
      expect(grid).not_to be_filtering_on
    end

    it 'reports what it is filtered by' do
      expect(grid(params: filter_params(name: 'lic')).filtered_by).to eq %w[name]
    end
  end
end
