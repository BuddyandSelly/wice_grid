ActiveRecord::Schema.define(version: 20260901000000) do
  create_table 'groups', force: :cascade do |t|
    t.string 'name'
  end

  create_table 'dummies', force: :cascade do |t|
    t.string   'name'
    t.text     'description'
    t.integer  'age'
    t.float    'rating'
    t.decimal  'price', precision: 8, scale: 2
    t.boolean  'active'
    t.date     'born_on'
    t.datetime 'seen_at'
    t.integer  'group_id'

    t.datetime 'created_at'
    t.datetime 'updated_at'
  end

  # the table the wice_grid:install generator adds for saved queries
  create_table 'wice_grid_serialized_queries', force: :cascade do |t|
    t.string   'name'
    t.string   'grid_name'
    t.text     'query'
    t.string   'description'

    t.datetime 'created_at'
    t.datetime 'updated_at'
  end
  add_index 'wice_grid_serialized_queries', 'grid_name'
end
