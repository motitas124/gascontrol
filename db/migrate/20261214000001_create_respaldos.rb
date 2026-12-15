class CreateRespaldos < ActiveRecord::Migration[7.1]
  # Copia de los datos de una gasolinera, tomada antes de ponerle datos nuevos
  # (la usa la "Comparativa actual" para mostrar los datos anteriores).
  def change
    create_table :respaldos do |t|
      t.references :gasolinera, null: false, foreign_key: true
      t.text :datos, null: false
      t.boolean :terminado, null: false, default: false
      t.timestamps
    end
  end
end
