# Compara los datos de antes con los de ahora de una misma gasolinera.
# Recibe dos Evaluacion: la anterior (sale de la copia) y la actual.
class ComparacionActual
  include FormatHelpers

  # Para decidir si la gasolinera mejoró: rojo < amarillo < verde
  NIVELES = { rojo: 0, amarillo: 1, verde: 2 }.freeze

  # Cada cifra de la tabla: nombre, método de Evaluacion, formato y qué sentido es
  # mejor (:mayor, :menor, o nil si no se juzga como buena ni mala)
  CIFRAS = [
    ['Ingresos por ventas',                :ingresos,          :money, :mayor],
    ['Costo del combustible vendido',      :costo_vendido,     :money, nil],
    ['Fletes',                             :fletes,            :money, :menor],
    ['Utilidad neta',                      :utilidad,          :money, :mayor],
    ['Margen neto',                        :margen,            :pct,   :mayor],
    ['Combustible vendido de lo comprado', :rotacion,          :pct,   :mayor],
    ['Galones que quedan',                 :galones_restantes, :gal,   nil],
    ['Problemas y riesgos reportados',     :n_riesgos,         :num,   :menor]
  ].freeze

  # direccion: :sube, :baja o :igual.  tendencia: :mejoro, :empeoro, :igual o :neutral
  Fila = Struct.new(:nombre, :antes, :ahora, :cambio, :direccion, :tendencia)

  attr_reader :anterior, :actual

  def initialize(anterior, actual)
    @anterior = anterior
    @actual   = actual
  end

  # Las filas de la tabla: una por cifra, más la decisión sugerida
  def filas
    @filas ||= CIFRAS.map { |nombre, metodo, formato, mejor| armar_fila(nombre, metodo, formato, mejor) } +
               [fila_decision]
  end

  # :mejoro, :empeoro o :igual (primero cuenta el color del semáforo; si no cambió,
  # cuenta la utilidad)
  def tendencia
    @tendencia ||=
      if nivel_actual > nivel_anterior then :mejoro
      elsif nivel_actual < nivel_anterior then :empeoro
      elsif sin_cambio?(money(diferencia_utilidad.abs)) then :igual
      else diferencia_utilidad > 0 ? :mejoro : :empeoro
      end
  end

  # Frase que resume el cambio
  def veredicto
    antes = anterior.etiqueta.downcase
    ahora = actual.etiqueta.downcase
    case tendencia
    when :mejoro
      if nivel_actual > nivel_anterior
        "Mejoró: la gasolinera pasó de #{antes} a #{ahora}."
      else
        "Sigue siendo #{ahora}, pero mejoró: la utilidad subió #{money(diferencia_utilidad)} " \
        "(de #{money(anterior.utilidad)} a #{money(actual.utilidad)})."
      end
    when :empeoro
      if nivel_actual < nivel_anterior
        "Empeoró: la gasolinera pasó de #{antes} a #{ahora}."
      else
        "Sigue siendo #{ahora}, pero empeoró: la utilidad bajó #{money(diferencia_utilidad.abs)} " \
        "(de #{money(anterior.utilidad)} a #{money(actual.utilidad)})."
      end
    else
      "No hubo cambios: sigue siendo #{ahora} y la utilidad es la misma."
    end
  end

  private

  def nivel_anterior
    NIVELES[anterior.nivel]
  end

  def nivel_actual
    NIVELES[actual.nivel]
  end

  def diferencia_utilidad
    actual.utilidad - anterior.utilidad
  end

  def armar_fila(nombre, metodo, formato, mejor)
    antes = anterior.public_send(metodo)
    ahora = actual.public_send(metodo)
    dif   = ahora - antes
    texto = texto_cambio(dif.abs, formato)

    if sin_cambio?(texto)
      Fila.new(nombre, texto_de(antes, formato), texto_de(ahora, formato), 'Sin cambio', :igual, :igual)
    else
      direccion = dif > 0 ? :sube : :baja
      signo     = dif > 0 ? '+' : '-'
      Fila.new(nombre, texto_de(antes, formato), texto_de(ahora, formato), "#{signo}#{texto}",
               direccion, tendencia_de(direccion, mejor))
    end
  end

  def fila_decision
    antes = anterior.accion || 'Ninguna'
    ahora = actual.accion || 'Ninguna'
    Fila.new('Decisión sugerida', antes, ahora, antes == ahora ? 'Sin cambio' : 'Cambió', :igual, :neutral)
  end

  def tendencia_de(direccion, mejor)
    return :neutral if mejor.nil?
    (mejor == :mayor) == (direccion == :sube) ? :mejoro : :empeoro
  end

  def texto_de(valor, formato)
    case formato
    when :money then money(valor)
    when :pct   then pct(valor)
    when :gal   then gal(valor)
    else valor.to_s
    end
  end

  # Igual que texto_de, pero los porcentajes se expresan en "puntos"
  def texto_cambio(valor, formato)
    formato == :pct ? "#{format('%.1f', valor.to_f)} puntos" : texto_de(valor, formato)
  end

  # Un cambio que se ve como cero ($0.00, 0.0 puntos, 0 gal...) cuenta como "sin cambio"
  def sin_cambio?(texto)
    texto.delete('^0-9').match?(/\A0*\z/)
  end
end
