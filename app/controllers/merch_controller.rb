class MerchController < ApplicationController
  PACKS = {
    "in-touch" => { title: "На связи", color: "pink", price: 300, count: 3 },
    "idea" => {
      title: "Есть мысль", color: "yellow", price: 600, count: 4,
      items: {
        accessories: "2 повседневных аксессуара",
        notes: "1 предмет для записей",
        antistress: "1 антистресс"
      }
    },
    "order" => { title: "Порядок", color: "green", price: 900, count: 5 },
    "to-go" => { title: "С собой", color: "blue", price: 1200, count: 6 }
  }.freeze

  before_action :authenticate_user!
  before_action :load_balance

  def index
    @packs = PACKS
    @selected_pack = PACKS.fetch(params[:pack], PACKS.fetch("idea"))
  end

  def agenda
  end

  def paperclips
    @transactions = current_user.paperclip_transactions.order(created_at: :desc, id: :desc)
  end

  private

  def load_balance
    @paperclip_balance = current_user.paperclip_transactions.sum(:amount)
  end
end
