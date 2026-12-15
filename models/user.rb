class User < ActiveRecord::Base
  has_secure_password   # encripta la contraseña con bcrypt
  has_many :gasolineras, dependent: :destroy

  before_validation do
    self.email = email.to_s.strip.downcase
    self.cedula = cedula.to_s.gsub(/\D/, '')
  end

  validates :email, presence: { message: 'El correo es obligatorio' },
                    format: { with: URI::MailTo::EMAIL_REGEXP, message: 'El correo no es válido' },
                    uniqueness: { message: 'Ese correo ya está registrado' }
  validates :cedula, presence: { message: 'La cédula es obligatoria' },
                     format: { with: /\A\d{10,13}\z/, message: 'La cédula debe tener entre 10 y 13 dígitos' },
                     uniqueness: { message: 'Esa cédula ya está registrada' }
  validates :password, length: { minimum: 6, message: 'La contraseña debe tener al menos 6 caracteres' },
                       if: -> { password.present? || new_record? }
end
