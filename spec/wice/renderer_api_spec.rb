describe Wice::GridRenderer do
  before do
    Dummy.delete_all
    Dummy.create!(name: 'Alice', age: 30)
  end

  # The renderer is the object the block of the grid helper is called with.
  def renderer(&block)
    result = nil
    render_grid(grid) do |g|
      g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
      g.column(name: 'Plain') { |dummy| dummy.id }
      result = block ? block.call(g) : g
    end
    result
  end

  it 'knows the view it renders into' do
    expect(renderer.config).to be view.config
    expect(renderer.controller).to be view.controller
  end

  it 'counts its columns' do
    expect(renderer.number_of_columns).to eq 2
  end

  it 'yields the labels of its columns' do
    labels = []
    renderer { |g| g.each_column_label { |label| labels << label } }

    expect(labels).to eq ['Name', 'Plain']
  end

  it 'yields only the columns with an attribute' do
    attributes = []
    renderer { |g| g.each_column_with_attribute { |column| attributes << column.attribute } }

    expect(attributes).to eq ['name']
  end

  it 'finds a column' do
    found = renderer { |g| g.find_one_for(:in_html) { |column| column.name == 'Plain' } }

    expect(found.name).to eq 'Plain'
  end

  describe 'the auto reloading capabilities a column reports' do
    def column_for(opts)
      result = nil
      render_grid(grid) do |g|
        g.column({ name: 'Column', auto_reload: true }.merge(opts)) { |dummy| dummy.name }
        result = g[opts[:attribute] ? "dummies.#{opts[:attribute]}" : nil] ||
                 g.send(:filter_columns).first
      end
      result
    end

    it 'reports a text input for a string column' do
      column = column_for(attribute: 'name')

      expect(column.has_auto_reloading_input?).to be true
      expect(column.auto_reloading_input_with_negation_checkbox?).to be_falsey
    end

    it 'reports a text input for an integer column' do
      expect(column_for(attribute: 'age').has_auto_reloading_input?).to be true
    end

    it 'reports a text input for a range filter' do
      column = column_for(attribute: 'age', filter_type: :range)

      expect(column.has_auto_reloading_input?).to be true
    end

    it 'reports a select for a dropdown filter' do
      column = column_for(attribute: 'name', custom_filter: :auto)

      expect(column.has_auto_reloading_select?).to be true
    end

    it 'reports a calendar for a jquery datepicker' do
      expect(column_for(attribute: 'born_on').has_auto_reloading_calendar?).to be true
    end

    it 'reports a calendar for a bootstrap datepicker' do
      column = column_for(attribute: 'born_on', filter_type: :bootstrap_datepicker)

      expect(column.has_auto_reloading_calendar?).to be true
    end

    it 'reports no calendar for an html5 datepicker' do
      column = column_for(attribute: 'born_on', filter_type: :html5_datepicker)

      expect(column.has_auto_reloading_calendar?).to be false
    end

    it 'reports no calendar for the rails date helper' do
      column = column_for(attribute: 'born_on', filter_type: :rails_date_helper)

      expect(column.has_auto_reloading_calendar?).to be false
    end

    it 'reports no calendar for the rails datetime helper' do
      column = column_for(attribute: 'seen_at', filter_type: :rails_datetime_helper)

      expect(column.has_auto_reloading_calendar?).to be false
    end

    it 'reports a checkbox for a string filter with a negation' do
      column = column_for(attribute: 'name', negation: true)

      expect(column.auto_reloading_input_with_negation_checkbox?).to be true
    end

    it 'reports nothing for an action column' do
      column = nil
      render_grid(grid) do |g|
        g.action_column
        g.column(name: 'Name', attribute: 'name') { |dummy| dummy.name }
        column = g.send(:filter_columns).first
      end

      expect(column.in_html).to be true
      expect(column.capable_of_hosting_filter_related_icons?).to be false
    end
  end

  describe 'the html of a detached filter' do
    it 'is rendered next to the filters in the table' do
      instance = grid
      view.define_grid(instance) do |g|
        g.column(name: 'Name', attribute: 'name', html: nil,
                 detach_with_id: :name_filter) { |dummy| dummy.name }
        g.column(name: 'Age', attribute: 'age') { |dummy| dummy.age }
      end

      expect(view.render_grid(instance)).to include('name="g[f][age][eq]"')
      expect(view.grid_filter(instance, :name_filter)).to include('name="g[f][name]"')
    end
  end

  describe 'the html attributes of a cell' do
    it 'take a hash from the block that has no class' do
      html = render_grid(grid) do |g|
        g.column(name: 'Name') { |dummy| [dummy.name, { id: 'from-block' }] }
      end

      expect(html).to include('id="from-block"')
    end
  end
end
