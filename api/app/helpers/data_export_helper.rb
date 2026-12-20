# frozen_string_literal: true

# Formatting of the readable version of the personal data export (see UserDataExport)
module DataExportHelper
  # Shown as their own column or sub-table, apart from the other fields of a record
  REFERENCE_KEYS = ['work', 'season', 'works', 'seasons'].freeze

  def data_export_fields(record)
    record.except(*REFERENCE_KEYS)
  end

  def data_export_label(key)
    t("data_export.fields.#{key}")
  end

  def data_export_value(key, value)
    return '—' if value.nil? || value == {}
    return data_export_hidden_content(value) if key == 'hidden_languages_by_work_type'
    return value.map { |name, option| "#{name} : #{option}" }.join(', ') if value.is_a?(Hash)
    return l(Time.zone.parse(value), format: t('data_export.date_format')).strip if key.end_with?('_at')
    return t("data_export.values.#{value}") if [true, false].include?(value)

    t("data_export.values.#{key}.#{value}", default: value.to_s)
  end

  def data_export_work(work)
    type = t("data_export.work_types.#{work['work_type']}", default: work['work_type'])
    season = work['season_number'] && t('data_export.season_label', number: work['season_number'])
    "#{[work['title'], season].compact.join(' — ')} (#{type})"
  end

  def data_export_season(season)
    label = t('data_export.season_label', number: season['number'])
    [data_export_work(season['work']), label, season['title']].compact.join(' — ')
  end

  private

  def data_export_hidden_content(hidden_content)
    hidden_content.map do |work_type, languages|
      names = languages.map { t("data_export.languages.#{it}", default: it) }
      "#{t("data_export.work_types.#{work_type}", default: work_type)} : #{names.join(', ')}"
    end.join(' ; ')
  end
end
