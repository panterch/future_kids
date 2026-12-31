# frozen_string_literal: true

# Two-factor authentication (see the TwoFactor concern). It is mandatory for
# every user created from now on; the existing ones may turn it on, and admins
# can make it mandatory for them on the user's form.
class AddTwoFactorToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      # the names devise-two-factor expects
      t.string :otp_secret
      t.integer :consumed_timestep
      t.boolean :otp_required_for_login, null: false, default: false
      t.string :otp_backup_codes, array: true, null: false, default: []

      t.boolean :two_factor_mandatory, null: false, default: false
    end
    change_column_default :users, :two_factor_mandatory, from: false, to: true
  end
end
