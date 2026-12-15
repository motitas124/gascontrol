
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

  helpers do
  
    def cargar_lista
      gasolineras = current_user.gasolineras
                                .includes(:compras, :ventas, :fletes, :respaldos)
                                .order(:nombre)
      @evs = gasolineras.map { |g| Evaluacion.new(g) }
    end
  end

  get '/comparativa-actual' do
    cargar_lista
    erb :comparativa_actual_elegir
  end

  post '/comparativa-actual' do
    gasolinera = current_user.gasolineras.find_by(id: params[:gasolinera_id])
    if gasolinera.nil?
      @error = 'Elige una gasolinera de la lista.'
      cargar_lista
      return erb(:comparativa_actual_elegir)
    end

    Respaldo.iniciar(gasolinera, continuar: session[:actualizando] == gasolinera.id)
    session[:actualizando] = gasolinera.id
    redirect "/gasolineras/#{gasolinera.id}/compras"
  end

  
  post '/gasolineras/:id/riesgos' do
    pass unless logged_in? && session[:actualizando] == params[:id].to_i

    gasolinera = current_user.gasolineras.find(params[:id])
    gasolinera.update(problemas: params[:problemas].to_s.strip, riesgos: params[:riesgos].to_s.strip)
    gasolinera.respaldos.where(terminado: false).update_all(terminado: true)
    session.delete(:actualizando)

    
    redirect(params[:accion] == 'agregar' ? '/gasolineras/nueva' : "/comparativa-actual/#{gasolinera.id}")
  end

  post '/comparativa-actual/salir' do
    id = session.delete(:actualizando)
    redirect id ? "/gasolineras/#{id}/resultado" : '/gasolineras/nueva'
  end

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
