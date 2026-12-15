require 'json'
require 'bigdecimal'

# Copia de los datos de una gasolinera, tomada justo antes de ponerle datos nuevos.
# La usa la "Comparativa actual" para mostrar los datos de antes junto a los de ahora.
#
# La copia se guarda como texto JSON en la columna "datos". Al leerla se arma un
# objeto sencillo con la misma forma que una gasolinera (compras, ventas, fletes,
# problemas y riesgos), así Evaluacion calcula las cifras de antes igual que las de ahora.
class Respaldo < ActiveRecord::Base
  belongs_to :gasolinera

  Datos      = Struct.new(:compras, :ventas, :fletes, :problemas, :riesgos)
  Linea      = Struct.new(:combustible, :galones, :precio)
  Transporte = Struct.new(:descripcion, :valor)

  # Toma una copia de los datos actuales de la gasolinera.
  # Si ya se estaba actualizando esa misma gasolinera (continuar: true) se reutiliza
  # la copia pendiente: así los datos "anteriores" son siempre los de antes de
  # cambiar algo, aunque se vuelva a entrar a la Comparativa actual a mitad de camino.
  def self.iniciar(gasolinera, continuar: false)
    pendiente = gasolinera.respaldos.where(terminado: false).order(:id).last
    return pendiente if continuar && pendiente

    gasolinera.respaldos.where(terminado: false).destroy_all
    gasolinera.respaldos.create!(datos: empaquetar(gasolinera).to_json)
  end

  # Convierte los datos de una gasolinera en un hash listo para guardarse como JSON.
  # Los números se guardan como texto para no perder decimales.
  def self.empaquetar(g)
    {
      'compras'   => g.compras.to_a.map { |c| linea_a_hash(c) },
      'ventas'    => g.ventas.to_a.map { |v| linea_a_hash(v) },
      'fletes'    => g.fletes.to_a.map { |f| { 'descripcion' => f.descripcion.to_s, 'valor' => f.valor.to_s('F') } },
      'problemas' => g.problemas.to_s,
      'riesgos'   => g.riesgos.to_s
    }
  end

  def self.linea_a_hash(l)
    { 'combustible' => l.combustible, 'galones' => l.galones.to_s('F'), 'precio' => l.precio.to_s('F') }
  end
  private_class_method :linea_a_hash

  # Los datos de antes, con la forma de una gasolinera
  def datos_anteriores
    h = JSON.parse(datos)
    Datos.new(
      h['compras'].map { |c| Linea.new(c['combustible'], BigDecimal(c['galones']), BigDecimal(c['precio'])) },
      h['ventas'].map  { |v| Linea.new(v['combustible'], BigDecimal(v['galones']), BigDecimal(v['precio'])) },
      h['fletes'].map  { |f| Transporte.new(f['descripcion'], BigDecimal(f['valor'])) },
      h['problemas'],
      h['riesgos']
    )
  end

  # Las cifras y el semáforo de antes
  def evaluacion_anterior
    Evaluacion.new(datos_anteriores)
  end
end
