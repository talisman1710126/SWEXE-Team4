class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :visits, dependent: :destroy
  has_many :spots, through: :visits

  # tourist? / admin? が使えるようになる
  enum :role, { tourist: 0, admin: 1 }, validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
end
