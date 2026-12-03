import 'package:pg_manager/core/utils/result.dart';
import 'package:pg_manager/domain/entities/app_user.dart';
import 'package:pg_manager/domain/entities/pg_notice.dart';
import 'package:pg_manager/domain/entities/pg_visitor.dart';

abstract interface class OperationsRepository {
  Future<Result<List<PgNotice>>> getNotices({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<PgNotice>> saveNotice({
    required AppUser user,
    required PgNotice notice,
  });

  Future<Result<void>> deleteNotice({
    required AppUser user,
    required String noticeId,
  });

  Future<Result<List<PgVisitor>>> getVisitors({
    required AppUser user,
    String? propertyId,
  });

  Future<Result<PgVisitor>> logVisitorEntry({
    required AppUser user,
    required PgVisitor visitor,
  });

  Future<Result<PgVisitor>> markVisitorCheckOut({
    required AppUser user,
    required String visitorId,
  });
}
