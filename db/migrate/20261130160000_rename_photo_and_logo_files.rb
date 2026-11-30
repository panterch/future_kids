# frozen_string_literal: true

# Uploaded photos are often named after the person, and the name ends up in
# the photo's URLs (and so in logs and error tracking). New uploads are stored
# as "photo.<ext>" / "logo.<ext>" (User#photo=, Site#logo=); this renames the
# existing ones and their stored variants. The file name is only part of the
# URL, the files are found by their signed id, so nothing else changes.
# The original names are dropped on purpose, there is no way back.
class RenamePhotoAndLogoFiles < ActiveRecord::Migration[8.1]
  def up
    rename_blobs('photo', "record_type = 'User' AND name = 'photo'")
    rename_blobs('logo', "record_type = 'Site' AND name = 'logo'")
  end

  def down
    # nothing to restore
  end

  private

  # the attached blobs and the blobs of their variants (stored as the
  # "image" attachment of an ActiveStorage::VariantRecord). The extension
  # comes from the content type, not the old name (as User::IMAGE_EXTENSIONS)
  def rename_blobs(base, attachment_condition)
    execute <<~SQL.squish
      UPDATE active_storage_blobs
      SET filename = '#{base}' || CASE content_type
                                    WHEN 'image/jpeg' THEN '.jpg'
                                    WHEN 'image/pjpeg' THEN '.jpg'
                                    WHEN 'image/png' THEN '.png'
                                    WHEN 'image/gif' THEN '.gif'
                                    ELSE ''
                                  END
      WHERE id IN (
        SELECT blob_id FROM active_storage_attachments WHERE #{attachment_condition}
        UNION
        SELECT variant_attachments.blob_id
        FROM active_storage_attachments variant_attachments
        JOIN active_storage_variant_records ON active_storage_variant_records.id = variant_attachments.record_id
        WHERE variant_attachments.record_type = 'ActiveStorage::VariantRecord'
          AND variant_attachments.name = 'image'
          AND active_storage_variant_records.blob_id IN (
            SELECT blob_id FROM active_storage_attachments WHERE #{attachment_condition}
          )
      )
    SQL
  end
end
