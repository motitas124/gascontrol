# "Comparativa actual": se elige una gasolinera que ya está registrada, se le
# ponen datos nuevos (con los mismos 5 pasos de siempre) y al final se ven los
# datos de antes junto a los de ahora.
#
# Cómo funciona:
#   1. GET  /comparativa-actual       elegir la gasolinera
#   2. POST /comparativa-actual       guarda una copia de sus datos (Respaldo) y
#                                     lleva a los pasos para poner los datos nuevos
#   3. POST /gasolineras/:id/riesgos  último paso: al terminar muestra la comparativa
#   4. GET  /comparativa-actual/:id   datos de antes vs datos de ahora
class ActualizacionesController < Sinatra::Base
  set :views, File.expand_path('../views', __dir__)

  helpers AuthHelpers, FormatHelpers

  before do
    require_login if request.path_info.start_with?('/comparativa-actual')
  end

  error ActiveRecord::RecordNotFound do
    status 404
    'Gasolinera no encontrada'
  end

  # ---------- 1. Elegir la gasolinera ----------
  get '/comparativa-actual' do
    @gasolineras = current_user.gasolineras.order(:nombre)
    erb :comparativa_actual_elegir
  end

  # ---------- 2. Guardar los datos de antes y pasar a poner los nuevos ----------
  post '/comparativa-actual' do
    @gasolineras = current_user.gasolineras.order(:nombre)
    gasolinera = @gasolineras.find_by(id: params[:gasolinera_id])
    if gasolinera.nil?
      @error = 'Elige una gasolinera de la lista.'
      return erb(:comparativa_actual_elegir)
    end

    # session[:actualizando] guarda cuál gasolinera se está actualizando
    Respaldo.iniciar(gasolinera, continuar: session[:actualizando] == gasolinera.id)
    session[:actualizando] = gasolinera.id
    redirect "/gasolineras/#{gasolinera.id}/compras"
  end

  # ---------- 3. Último paso (riesgos) cuando se está actualizando ----------
  # Si no se está actualizando esa gasolinera, "pass" deja que atienda la ruta
  # normal de GasolinerasController.
  post '/gasolineras/:id/riesgos' do
    pass unless logged_in? && session[:actualizando] == params[:id].to_i

    gasolinera = current_user.gasolineras.find(params[:id])
    gasolinera.update(problemas: params[:problemas].to_s.strip, riesgos: params[:riesgos].to_s.strip)
    gasolinera.respaldos.where(terminado: false).update_all(terminado: true)
    session.delete(:actualizando)
    redirect "/comparativa-actual/#{gasolinera.id}"
  end

  # ---------- Dejar de comparar (los datos que ya se escribieron se quedan) ----------
  post '/comparativa-actual/salir' do
    id = session.delete(:actualizando)
    redirect id ? "/gasolineras/#{id}/resultado" : '/gasolineras/nueva'
  end

  # ---------- 4. La comparativa: datos de antes vs datos de ahora ----------
  get '/comparativa-actual/:id' do
    @gasolinera = current_user.gasolineras.find(params[:id])
    respaldo = @gasolinera.respaldos.order(:id).last
    redirect '/comparativa-actual' if respaldo.nil?

    @anterior = respaldo.evaluacion_anterior
    @actual   = Evaluacion.new(@gasolinera)
    @cambio   = ComparacionActual.new(@anterior, @actual)
    erb :comparativa_actual
  end
end
