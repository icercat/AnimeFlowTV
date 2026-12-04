import 'package:anime_flow/shared/models/bangumi/calendar_item.dart';
import 'package:anime_flow/shared/models/bangumi/hot_item.dart' as hot;
import 'package:anime_flow/shared/models/bangumi/image_five_item.dart';
import 'package:anime_flow/shared/models/bangumi/subject_item.dart';
import 'package:anime_flow/shared/models/bangumi/subjects_info_item.dart';
import 'package:anime_flow/shared/models/player/bangumi/episodes_item.dart';
import 'package:anime_flow/shared/models/search/search_suggestions_item.dart';
import 'package:dio/dio.dart';

/// Public, read-only Bangumi metadata for TV builds without Flow credentials.
class PublicBangumiCatalog {
  static final _dio = Dio(BaseOptions(
    baseUrl: 'https://api.bgm.tv',
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    headers: {
      'User-Agent':
          'icercat/AnimeFlowTV (https://github.com/icercat/AnimeFlowTV)',
    },
  ));

  static List<Map<String, dynamic>> _rows(Object? items) =>
      (items as List? ?? const []).whereType<Map<String, dynamic>>().toList();

  static Map<String, dynamic> _rating(Object? value) {
    final rating = value as Map<String, dynamic>? ?? const {};
    final counts = rating['count'] as Map<String, dynamic>? ?? const {};
    return {
      'rank': rating['rank'] ?? 0,
      'total': rating['total'] ?? 0,
      'score': rating['score'] ?? 0,
      'count': [for (var i = 1; i <= 10; i++) counts['$i'] ?? 0],
    };
  }

  static Subject _subject(Map<String, dynamic> json) => Subject.fromJson({
        ...json,
        'nameCN': json['name_cn'],
        'info': json['summary'] ?? '',
        'metaTags': json['meta_tags'],
        'locked': json['locked'] ?? false,
        'nsfw': json['nsfw'] ?? false,
        'rating': _rating(json['rating']),
      });

  static Future<hot.HotItem> rankedAnime(
    int limit,
    int offset, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v0/subjects',
      queryParameters: {
        'type': 2,
        'sort': 'rank',
        'limit': limit,
        'offset': offset
      },
      cancelToken: cancelToken,
    );
    final page = response.data!;
    return hot.HotItem(
      data: [
        for (final row in _rows(page['data']))
          hot.Data(
            subject: _subject(row),
            count: (row['collection'] as Map?)?['doing'] as int? ?? 0,
          ),
      ],
      total: page['total'] as int,
    );
  }

  static Future<Calendar> calendar({CancelToken? cancelToken}) async {
    final response = await _dio.get<List<dynamic>>(
      '/calendar',
      cancelToken: cancelToken,
    );
    return Calendar(calendarData: {
      for (final day in _rows(response.data))
        (day['weekday'] as Map)['id'].toString(): [
          for (final item in _rows(day['items']))
            CalendarItem(
              subject: _subject(item),
              watchers: (item['collection'] as Map?)?['doing'] as int? ?? 0,
              episodeCount: item['eps'] as int? ?? 0,
            ),
        ],
    });
  }

  static Future<SubjectItem> search(
    String keyword, {
    required int limit,
    required int offset,
    int type = 2,
    List<String>? tags,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v0/search/subjects',
      queryParameters: {'limit': limit, 'offset': offset},
      data: {
        'keyword': keyword,
        'filter': {
          'type': [type],
          'nsfw': false,
          if (tags != null && tags.isNotEmpty) 'tag': tags,
        },
      },
    );
    final page = response.data!;
    return SubjectItem(
      data: _rows(page['data']).map(_subject).toList(),
      total: page['total'] as int,
    );
  }

  static Future<SearchSuggestionsItem> suggestions(
    String keyword, {
    required int type,
    required int limit,
  }) async {
    final results = await search(keyword, type: type, limit: limit, offset: 0);
    return SearchSuggestionsItem(data: [
      for (final item in results.data)
        SearchSuggestion(id: item.id, name: item.name, nameCn: item.nameCN),
    ]);
  }

  static Future<SubjectsInfoItem> subject(
    int id, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v0/subjects/$id',
      cancelToken: cancelToken,
    );
    final json = response.data!;
    final subject = _subject(json);
    final platform = json['platform'] as String? ?? '';
    final date = DateTime.tryParse(json['date'] as String? ?? '');
    return SubjectsInfoItem.fromJson({
      ...subject.toJson(),
      'airtime': date == null
          ? null
          : {
              'date': json['date'],
              'year': date.year,
              'month': date.month,
              'weekday': date.weekday,
            },
      'collection': {
        '1': (json['collection'] as Map?)?['wish'] ?? 0,
        '2': (json['collection'] as Map?)?['collect'] ?? 0,
        '3': (json['collection'] as Map?)?['doing'] ?? 0,
        '4': (json['collection'] as Map?)?['on_hold'] ?? 0,
        '5': (json['collection'] as Map?)?['dropped'] ?? 0,
      },
      'eps': json['eps'] ?? 0,
      'infobox': [
        for (final entry in _rows(json['infobox']))
          {
            'key': entry['key'],
            'values': entry['value'] is List
                ? [
                    for (final value in _rows(entry['value']))
                      {'v': value['v']?.toString() ?? ''},
                  ]
                : [
                    {'v': entry['value']?.toString() ?? ''},
                  ],
          },
      ],
      'platform': {
        'id': 0,
        'type': platform,
        'typeCN': platform,
        'alias': '',
        'order': 0,
        'enableHeader': false,
        'wikiTpl': '',
      },
      'redirect': 0,
      'series': json['series'] ?? false,
      'seriesEntry': 0,
      'summary': json['summary'] ?? '',
      'volumes': json['volumes'] ?? 0,
      'tags': _rows(json['tags']),
      'images': (json['images'] ?? ImageFiveItem.empty.toJson()),
    });
  }

  static Future<EpisodesItem> episodes(
    int id,
    int limit,
    int offset, {
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v0/episodes',
      queryParameters: {'subject_id': id, 'limit': limit, 'offset': offset},
      cancelToken: cancelToken,
    );
    final page = response.data!;
    return EpisodesItem.fromJson({
      ...page,
      'data': [
        for (final row in _rows(page['data']))
          {...row, 'nameCN': row['name_cn'], 'subjectID': row['subject_id']},
      ],
    });
  }
}
