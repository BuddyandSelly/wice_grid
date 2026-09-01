describe Wice::Controller do
  describe '#initialize_grid' do
    it 'builds a grid and remembers it' do
      grid = controller.send(:initialize_grid, Dummy)

      expect(grid).to be_a(Wice::WiceGrid)
      expect(controller.send(:wice_grid_instances)).to eq [grid]
    end

    it 'remembers every grid of the action' do
      first = controller.send(:initialize_grid, Dummy, name: 'g1')
      second = controller.send(:initialize_grid, Dummy, name: 'g2')

      expect(controller.send(:wice_grid_instances)).to eq [first, second]
    end
  end

  describe '#export_grid_if_requested' do
    context 'when no csv export was requested' do
      before { controller.send(:initialize_grid, Dummy) }

      it 'returns false' do
        expect(controller.send(:export_grid_if_requested)).to be false
      end

      it 'calls the block instead' do
        expect { |block| controller.send(:export_grid_if_requested, &block) }.to yield_control
      end
    end

    context 'when a csv export was requested' do
      # Exactly one grid per example: export_grid_if_requested exports the first
      # grid of the action that was asked for csv.
      def csv_grid(opts = {})
        options = { name: 'g', enable_export_to_csv: true }.merge(opts)
        grid = controller(g: { export: 'csv' }).send(:initialize_grid, Dummy, options)
        controller.instance_variable_set(:@grid, grid)
        grid
      end

      before { allow(controller).to receive(:send_file) }

      it 'renders the grid partial and sends the file' do
        csv_grid

        expect(controller).to receive(:send_file)
          .with(a_kind_of(String), hash_including(filename: 'g.csv'))

        expect(controller.send(:export_grid_if_requested)).to be true
      end

      it 'writes the columns and the rows into the file' do
        csv_grid
        csv_path = nil
        allow(controller).to receive(:send_file) { |path, _opts| csv_path = path }

        controller.send(:export_grid_if_requested)

        expect(File.read(csv_path)).to include('Name', 'test')
      end

      it 'takes the file name from the grid' do
        csv_grid(csv_file_name: 'dummies')

        expect(controller).to receive(:send_file)
          .with(anything, hash_including(filename: 'dummies.csv'))

        controller.send(:export_grid_if_requested)
      end

      it 'takes the template name from the options' do
        csv_grid

        expect(controller).to receive(:render_to_string)
          .with(partial: 'g_grid').and_call_original

        controller.send(:export_grid_if_requested, 'g' => 'g_grid')
      end

      it 'defaults the encoding to utf-8' do
        csv_grid

        expect(controller).to receive(:send_file)
          .with(anything, hash_including(type: 'text/csv; charset=utf-8'))

        controller.send(:export_grid_if_requested)
      end

      it 'takes the encoding from the grid' do
        csv_grid(csv_encoding: 'iso-8859-1:utf-8')

        expect(controller).to receive(:send_file)
          .with(anything, hash_including(type: 'text/csv; charset=iso-8859-1'))

        controller.send(:export_grid_if_requested)
      end

      it 'uses the field separator of the grid' do
        csv_grid(csv_field_separator: ';')
        csv_path = nil
        allow(controller).to receive(:send_file) { |path, _opts| csv_path = path }

        controller.send(:export_grid_if_requested)

        expect(File.read(csv_path)).to include('Name;Age')
      end
    end
  end

  describe '#wice_grid_custom_filter_params' do
    it 'builds the filter parameter of a column' do
      params = controller.send(:wice_grid_custom_filter_params, attribute: 'name', value: 'test')

      expect(params).to eq('grid[f][name][]' => 'test')
    end

    it 'takes the name of the grid' do
      params = controller.send(:wice_grid_custom_filter_params, grid_name: 'g', attribute: 'name', value: 'x')

      expect(params).to eq('g[f][name][]' => 'x')
    end

    it 'qualifies the attribute with the table of a model class' do
      params = controller.send(:wice_grid_custom_filter_params, attribute: 'name', value: 'x', model: Dummy)

      expect(params).to eq('grid[f][dummies.name][]' => 'x')
    end

    it 'accepts the model as a string' do
      params = controller.send(:wice_grid_custom_filter_params, attribute: 'name', value: 'x', model: 'Dummy')

      expect(params).to eq('grid[f][dummies.name][]' => 'x')
    end

    it 'requires an attribute' do
      expect { controller.send(:wice_grid_custom_filter_params, value: 'x') }
        .to raise_error(Wice::WiceGridArgumentError, /:attribute is a mandatory argument/)
    end

    it 'requires a value' do
      expect { controller.send(:wice_grid_custom_filter_params, attribute: 'name') }
        .to raise_error(Wice::WiceGridArgumentError, /:value is a mandatory argument/)
    end
  end

  describe '.save_wice_grid_queries' do
    it 'adds the query actions to the controller' do
      klass = Class.new(ActionController::Base) { include Wice::Controller }

      klass.save_wice_grid_queries

      expect(klass.include?(Wice::SerializedQueriesControllerMixin)).to be true
    end
  end
end
