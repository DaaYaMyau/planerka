class PaperclipTransaction < ApplicationRecord
  belongs_to :user

  validates :amount, numericality: { only_integer: true, other_than: 0, message: "Укажите ненулевое целое число" }
  validates :reason, presence: { message: "Укажите причину операции" }
  validates :source_key, presence: { message: "Укажите устойчивый ключ операции" },
                         uniqueness: { scope: :user_id, message: "Эта операция уже записана" }
end
