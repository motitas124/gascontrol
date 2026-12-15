class AddCedulaToUsers < ActiveRecord::Migration[7.1]
  def up
    add_column :users, :cedula, :string

    say_with_time "Asignando cédulas temporales a usuarios existentes" do
      execute <<~SQL.squish
        UPDATE users
        SET cedula = printf('%011d', id)
        WHERE cedula IS NULL OR trim(cedula) = ''
      SQL
    end

    change_column_null :users, :cedula, false
    add_index :users, :cedula, unique: true
  end

  def down
    remove_index :users, :cedula
    remove_column :users, :cedula
  end
end
