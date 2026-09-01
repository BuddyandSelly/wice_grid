describe 'the date filters of the rails helpers' do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', born_on: Date.new(1990, 1, 2), seen_at: Time.utc(2020, 3, 4, 5, 6))
    Dummy.create!(name: 'Bob', born_on: Date.new(1980, 6, 7), seen_at: Time.utc(2010, 8, 9, 10, 11))
  end

  def date_names(filters, filter_type: :rails_date_helper, attribute: 'born_on')
    grid_names(params: filter_params(attribute => filters)) do |g|
      g.column(name: 'Date', attribute: attribute, filter_type: filter_type) { |dummy| dummy.name }
    end
  end

  describe 'the date helper' do
    it 'renders a select for every part of the date' do
      html = render_grid(grid) do |g|
        g.column(name: 'Born', attribute: 'born_on', filter_type: :rails_date_helper) { |d| d.born_on }
      end

      expect(html).to include('g[f][born_on][fr][year]')
      expect(html).to include('g[f][born_on][fr][month]')
      expect(html).to include('g[f][born_on][fr][day]')
    end

    it 'matches from a date' do
      filters = { fr: { year: '1985', month: '1', day: '1' } }

      expect(date_names(filters)).to eq %w[Alice]
    end

    it 'matches up to a date' do
      filters = { to: { year: '1985', month: '1', day: '1' } }

      expect(date_names(filters)).to eq %w[Bob]
    end

    it 'matches a range' do
      filters = { fr: { year: '1985', month: '1', day: '1' },
                  to: { year: '1995', month: '1', day: '1' } }

      expect(date_names(filters)).to eq %w[Alice]
    end

    it 'ignores a date without parts' do
      expect(date_names({ fr: { year: '', month: '', day: '' } })).to eq %w[Alice Bob]
    end

    it 'ignores an empty filter' do
      expect(date_names({})).to eq %w[Alice Bob]
    end
  end

  describe 'the datetime helper' do
    it 'renders a select for every part of the time' do
      html = render_grid(grid) do |g|
        g.column(name: 'Seen', attribute: 'seen_at',
                 filter_type: :rails_datetime_helper) { |d| d.seen_at }
      end

      expect(html).to include('g[f][seen_at][fr][hour]')
      expect(html).to include('g[f][seen_at][fr][minute]')
    end

    it 'matches from a time' do
      filters = { fr: { year: '2015', month: '1', day: '1', hour: '0', minute: '0' } }

      expect(date_names(filters, filter_type: :rails_datetime_helper, attribute: 'seen_at'))
        .to eq %w[Alice]
    end
  end

  describe 'a datepicker filter' do
    it 'ignores an empty date' do
      names = grid_names(params: filter_params(born_on: { fr: '' })) do |g|
        g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.name }
      end

      expect(names).to eq %w[Alice Bob]
    end

    it 'ignores a date it cannot parse' do
      names = grid_names(params: filter_params(born_on: { fr: 'not a date' })) do |g|
        g.column(name: 'Born', attribute: 'born_on') { |dummy| dummy.name }
      end

      expect(names).to eq %w[Alice Bob]
    end
  end
end
