# Only configure encryption if all keys are present
# This allows the app to boot during build time without encryption keys
if ENV["ENCRYPTION_PRIMARY_KEY"].present? && 
   ENV["ENCRYPTION_DETERMINISTIC_KEY"].present? && 
   ENV["ENCRYPTION_KEY_DERIVATION_SALT"].present?
  Rails.application.config.active_record.encryption.primary_key = ENV["ENCRYPTION_PRIMARY_KEY"]
  Rails.application.config.active_record.encryption.deterministic_key = ENV["ENCRYPTION_DETERMINISTIC_KEY"]
  Rails.application.config.active_record.encryption.key_derivation_salt = ENV["ENCRYPTION_KEY_DERIVATION_SALT"]
end
