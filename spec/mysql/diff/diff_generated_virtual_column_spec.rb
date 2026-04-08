# frozen_string_literal: true

describe 'Ridgepole::Client.diff', :unit do
  context 'when generated column expressions differ only by MySQL normalization' do
    before do
      allow(Ridgepole::ConnectionAdapters).to receive(:mysql?).and_return(true)
    end

    let(:actual_dsl) do
      <<-RUBY
        create_table "generated_column_repros", force: :cascade do |t|
          t.datetime "deleted_at"
          t.virtual "active_unique_key", type: :integer, as: "if((`deleted_at` is null),1,NULL)", stored: true
        end
      RUBY
    end

    let(:expected_dsl) do
      <<-RUBY
        create_table "generated_column_repros", force: :cascade do |t|
          t.datetime "deleted_at"
          t.virtual "active_unique_key", type: :integer, as: "if(`deleted_at` IS NULL,1,NULL)", stored: true
        end
      RUBY
    end

    it 'does not report a change' do
      delta = Ridgepole::Client.diff(actual_dsl, expected_dsl)

      expect(delta.differ?).to be_falsey
      expect(delta.script).to eq('')
    end
  end

  context 'when generated column expressions are semantically different' do
    before do
      allow(Ridgepole::ConnectionAdapters).to receive(:mysql?).and_return(true)
    end

    let(:actual_dsl) do
      <<-RUBY
        create_table "generated_column_repros", force: :cascade do |t|
          t.datetime "deleted_at"
          t.virtual "active_unique_key", type: :integer, as: "if((`deleted_at` is null),1,NULL)", stored: true
        end
      RUBY
    end

    let(:expected_dsl) do
      <<-RUBY
        create_table "generated_column_repros", force: :cascade do |t|
          t.datetime "deleted_at"
          t.virtual "active_unique_key", type: :integer, as: "if(`deleted_at` IS NOT NULL,1,NULL)", stored: true
        end
      RUBY
    end

    it 'still reports a change' do
      delta = Ridgepole::Client.diff(actual_dsl, expected_dsl)

      expect(delta.differ?).to be_truthy
      expect(delta.script).to include('IS NOT NULL')
    end
  end
end
