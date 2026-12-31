// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ProfileRowsTable extends ProfileRows
    with TableInfo<$ProfileRowsTable, ProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfileRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _displayNameMeta =
      const VerificationMeta('displayName');
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
      'display_name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _languageMeta =
      const VerificationMeta('language');
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
      'language', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('en'));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [userId, displayName, phone, language, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profile_rows';
  @override
  VerificationContext validateIntegrity(Insertable<ProfileRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
          _displayNameMeta,
          displayName.isAcceptableOrUnknown(
              data['display_name']!, _displayNameMeta));
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    } else if (isInserting) {
      context.missing(_phoneMeta);
    }
    if (data.containsKey('language')) {
      context.handle(_languageMeta,
          language.isAcceptableOrUnknown(data['language']!, _languageMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  ProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfileRow(
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      displayName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}display_name'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      language: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}language'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $ProfileRowsTable createAlias(String alias) {
    return $ProfileRowsTable(attachedDatabase, alias);
  }
}

class ProfileRow extends DataClass implements Insertable<ProfileRow> {
  final String userId;
  final String displayName;
  final String phone;
  final String language;
  final DateTime updatedAt;
  const ProfileRow(
      {required this.userId,
      required this.displayName,
      required this.phone,
      required this.language,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['display_name'] = Variable<String>(displayName);
    map['phone'] = Variable<String>(phone);
    map['language'] = Variable<String>(language);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  ProfileRowsCompanion toCompanion(bool nullToAbsent) {
    return ProfileRowsCompanion(
      userId: Value(userId),
      displayName: Value(displayName),
      phone: Value(phone),
      language: Value(language),
      updatedAt: Value(updatedAt),
    );
  }

  factory ProfileRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfileRow(
      userId: serializer.fromJson<String>(json['userId']),
      displayName: serializer.fromJson<String>(json['displayName']),
      phone: serializer.fromJson<String>(json['phone']),
      language: serializer.fromJson<String>(json['language']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'displayName': serializer.toJson<String>(displayName),
      'phone': serializer.toJson<String>(phone),
      'language': serializer.toJson<String>(language),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  ProfileRow copyWith(
          {String? userId,
          String? displayName,
          String? phone,
          String? language,
          DateTime? updatedAt}) =>
      ProfileRow(
        userId: userId ?? this.userId,
        displayName: displayName ?? this.displayName,
        phone: phone ?? this.phone,
        language: language ?? this.language,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  ProfileRow copyWithCompanion(ProfileRowsCompanion data) {
    return ProfileRow(
      userId: data.userId.present ? data.userId.value : this.userId,
      displayName:
          data.displayName.present ? data.displayName.value : this.displayName,
      phone: data.phone.present ? data.phone.value : this.phone,
      language: data.language.present ? data.language.value : this.language,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRow(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('phone: $phone, ')
          ..write('language: $language, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(userId, displayName, phone, language, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfileRow &&
          other.userId == this.userId &&
          other.displayName == this.displayName &&
          other.phone == this.phone &&
          other.language == this.language &&
          other.updatedAt == this.updatedAt);
}

class ProfileRowsCompanion extends UpdateCompanion<ProfileRow> {
  final Value<String> userId;
  final Value<String> displayName;
  final Value<String> phone;
  final Value<String> language;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const ProfileRowsCompanion({
    this.userId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.phone = const Value.absent(),
    this.language = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfileRowsCompanion.insert({
    required String userId,
    required String displayName,
    required String phone,
    this.language = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : userId = Value(userId),
        displayName = Value(displayName),
        phone = Value(phone),
        updatedAt = Value(updatedAt);
  static Insertable<ProfileRow> custom({
    Expression<String>? userId,
    Expression<String>? displayName,
    Expression<String>? phone,
    Expression<String>? language,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (displayName != null) 'display_name': displayName,
      if (phone != null) 'phone': phone,
      if (language != null) 'language': language,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfileRowsCompanion copyWith(
      {Value<String>? userId,
      Value<String>? displayName,
      Value<String>? phone,
      Value<String>? language,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return ProfileRowsCompanion(
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      phone: phone ?? this.phone,
      language: language ?? this.language,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfileRowsCompanion(')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('phone: $phone, ')
          ..write('language: $language, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BusinessRowsTable extends BusinessRows
    with TableInfo<$BusinessRowsTable, BusinessRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BusinessRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _taglineMeta =
      const VerificationMeta('tagline');
  @override
  late final GeneratedColumn<String> tagline = GeneratedColumn<String>(
      'tagline', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, userId, name, tagline, phone, address, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'business_rows';
  @override
  VerificationContext validateIntegrity(Insertable<BusinessRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('tagline')) {
      context.handle(_taglineMeta,
          tagline.isAcceptableOrUnknown(data['tagline']!, _taglineMeta));
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BusinessRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BusinessRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      tagline: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tagline'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $BusinessRowsTable createAlias(String alias) {
    return $BusinessRowsTable(attachedDatabase, alias);
  }
}

class BusinessRow extends DataClass implements Insertable<BusinessRow> {
  final String id;
  final String userId;
  final String name;
  final String tagline;
  final String phone;
  final String address;
  final DateTime updatedAt;
  const BusinessRow(
      {required this.id,
      required this.userId,
      required this.name,
      required this.tagline,
      required this.phone,
      required this.address,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['name'] = Variable<String>(name);
    map['tagline'] = Variable<String>(tagline);
    map['phone'] = Variable<String>(phone);
    map['address'] = Variable<String>(address);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  BusinessRowsCompanion toCompanion(bool nullToAbsent) {
    return BusinessRowsCompanion(
      id: Value(id),
      userId: Value(userId),
      name: Value(name),
      tagline: Value(tagline),
      phone: Value(phone),
      address: Value(address),
      updatedAt: Value(updatedAt),
    );
  }

  factory BusinessRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BusinessRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      tagline: serializer.fromJson<String>(json['tagline']),
      phone: serializer.fromJson<String>(json['phone']),
      address: serializer.fromJson<String>(json['address']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'name': serializer.toJson<String>(name),
      'tagline': serializer.toJson<String>(tagline),
      'phone': serializer.toJson<String>(phone),
      'address': serializer.toJson<String>(address),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  BusinessRow copyWith(
          {String? id,
          String? userId,
          String? name,
          String? tagline,
          String? phone,
          String? address,
          DateTime? updatedAt}) =>
      BusinessRow(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        name: name ?? this.name,
        tagline: tagline ?? this.tagline,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  BusinessRow copyWithCompanion(BusinessRowsCompanion data) {
    return BusinessRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      tagline: data.tagline.present ? data.tagline.value : this.tagline,
      phone: data.phone.present ? data.phone.value : this.phone,
      address: data.address.present ? data.address.value : this.address,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BusinessRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('tagline: $tagline, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, name, tagline, phone, address, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BusinessRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.tagline == this.tagline &&
          other.phone == this.phone &&
          other.address == this.address &&
          other.updatedAt == this.updatedAt);
}

class BusinessRowsCompanion extends UpdateCompanion<BusinessRow> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> name;
  final Value<String> tagline;
  final Value<String> phone;
  final Value<String> address;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const BusinessRowsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.tagline = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BusinessRowsCompanion.insert({
    required String id,
    required String userId,
    required String name,
    this.tagline = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        userId = Value(userId),
        name = Value(name),
        updatedAt = Value(updatedAt);
  static Insertable<BusinessRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? name,
    Expression<String>? tagline,
    Expression<String>? phone,
    Expression<String>? address,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (tagline != null) 'tagline': tagline,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BusinessRowsCompanion copyWith(
      {Value<String>? id,
      Value<String>? userId,
      Value<String>? name,
      Value<String>? tagline,
      Value<String>? phone,
      Value<String>? address,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return BusinessRowsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (tagline.present) {
      map['tagline'] = Variable<String>(tagline.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BusinessRowsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('tagline: $tagline, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConsentRowsTable extends ConsentRows
    with TableInfo<$ConsentRowsTable, ConsentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConsentRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _policyVersionMeta =
      const VerificationMeta('policyVersion');
  @override
  late final GeneratedColumn<String> policyVersion = GeneratedColumn<String>(
      'policy_version', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _purposeMeta =
      const VerificationMeta('purpose');
  @override
  late final GeneratedColumn<String> purpose = GeneratedColumn<String>(
      'purpose', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _grantedAtMeta =
      const VerificationMeta('grantedAt');
  @override
  late final GeneratedColumn<DateTime> grantedAt = GeneratedColumn<DateTime>(
      'granted_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _withdrawnAtMeta =
      const VerificationMeta('withdrawnAt');
  @override
  late final GeneratedColumn<DateTime> withdrawnAt = GeneratedColumn<DateTime>(
      'withdrawn_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [id, userId, policyVersion, purpose, grantedAt, withdrawnAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'consent_rows';
  @override
  VerificationContext validateIntegrity(Insertable<ConsentRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('policy_version')) {
      context.handle(
          _policyVersionMeta,
          policyVersion.isAcceptableOrUnknown(
              data['policy_version']!, _policyVersionMeta));
    } else if (isInserting) {
      context.missing(_policyVersionMeta);
    }
    if (data.containsKey('purpose')) {
      context.handle(_purposeMeta,
          purpose.isAcceptableOrUnknown(data['purpose']!, _purposeMeta));
    } else if (isInserting) {
      context.missing(_purposeMeta);
    }
    if (data.containsKey('granted_at')) {
      context.handle(_grantedAtMeta,
          grantedAt.isAcceptableOrUnknown(data['granted_at']!, _grantedAtMeta));
    } else if (isInserting) {
      context.missing(_grantedAtMeta);
    }
    if (data.containsKey('withdrawn_at')) {
      context.handle(
          _withdrawnAtMeta,
          withdrawnAt.isAcceptableOrUnknown(
              data['withdrawn_at']!, _withdrawnAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConsentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConsentRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      policyVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}policy_version'])!,
      purpose: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}purpose'])!,
      grantedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}granted_at'])!,
      withdrawnAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}withdrawn_at']),
    );
  }

  @override
  $ConsentRowsTable createAlias(String alias) {
    return $ConsentRowsTable(attachedDatabase, alias);
  }
}

class ConsentRow extends DataClass implements Insertable<ConsentRow> {
  final String id;
  final String userId;
  final String policyVersion;
  final String purpose;
  final DateTime grantedAt;
  final DateTime? withdrawnAt;
  const ConsentRow(
      {required this.id,
      required this.userId,
      required this.policyVersion,
      required this.purpose,
      required this.grantedAt,
      this.withdrawnAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['policy_version'] = Variable<String>(policyVersion);
    map['purpose'] = Variable<String>(purpose);
    map['granted_at'] = Variable<DateTime>(grantedAt);
    if (!nullToAbsent || withdrawnAt != null) {
      map['withdrawn_at'] = Variable<DateTime>(withdrawnAt);
    }
    return map;
  }

  ConsentRowsCompanion toCompanion(bool nullToAbsent) {
    return ConsentRowsCompanion(
      id: Value(id),
      userId: Value(userId),
      policyVersion: Value(policyVersion),
      purpose: Value(purpose),
      grantedAt: Value(grantedAt),
      withdrawnAt: withdrawnAt == null && nullToAbsent
          ? const Value.absent()
          : Value(withdrawnAt),
    );
  }

  factory ConsentRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConsentRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      policyVersion: serializer.fromJson<String>(json['policyVersion']),
      purpose: serializer.fromJson<String>(json['purpose']),
      grantedAt: serializer.fromJson<DateTime>(json['grantedAt']),
      withdrawnAt: serializer.fromJson<DateTime?>(json['withdrawnAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'policyVersion': serializer.toJson<String>(policyVersion),
      'purpose': serializer.toJson<String>(purpose),
      'grantedAt': serializer.toJson<DateTime>(grantedAt),
      'withdrawnAt': serializer.toJson<DateTime?>(withdrawnAt),
    };
  }

  ConsentRow copyWith(
          {String? id,
          String? userId,
          String? policyVersion,
          String? purpose,
          DateTime? grantedAt,
          Value<DateTime?> withdrawnAt = const Value.absent()}) =>
      ConsentRow(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        policyVersion: policyVersion ?? this.policyVersion,
        purpose: purpose ?? this.purpose,
        grantedAt: grantedAt ?? this.grantedAt,
        withdrawnAt: withdrawnAt.present ? withdrawnAt.value : this.withdrawnAt,
      );
  ConsentRow copyWithCompanion(ConsentRowsCompanion data) {
    return ConsentRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      policyVersion: data.policyVersion.present
          ? data.policyVersion.value
          : this.policyVersion,
      purpose: data.purpose.present ? data.purpose.value : this.purpose,
      grantedAt: data.grantedAt.present ? data.grantedAt.value : this.grantedAt,
      withdrawnAt:
          data.withdrawnAt.present ? data.withdrawnAt.value : this.withdrawnAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConsentRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('policyVersion: $policyVersion, ')
          ..write('purpose: $purpose, ')
          ..write('grantedAt: $grantedAt, ')
          ..write('withdrawnAt: $withdrawnAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, policyVersion, purpose, grantedAt, withdrawnAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConsentRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.policyVersion == this.policyVersion &&
          other.purpose == this.purpose &&
          other.grantedAt == this.grantedAt &&
          other.withdrawnAt == this.withdrawnAt);
}

class ConsentRowsCompanion extends UpdateCompanion<ConsentRow> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> policyVersion;
  final Value<String> purpose;
  final Value<DateTime> grantedAt;
  final Value<DateTime?> withdrawnAt;
  final Value<int> rowid;
  const ConsentRowsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.policyVersion = const Value.absent(),
    this.purpose = const Value.absent(),
    this.grantedAt = const Value.absent(),
    this.withdrawnAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConsentRowsCompanion.insert({
    required String id,
    required String userId,
    required String policyVersion,
    required String purpose,
    required DateTime grantedAt,
    this.withdrawnAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        userId = Value(userId),
        policyVersion = Value(policyVersion),
        purpose = Value(purpose),
        grantedAt = Value(grantedAt);
  static Insertable<ConsentRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? policyVersion,
    Expression<String>? purpose,
    Expression<DateTime>? grantedAt,
    Expression<DateTime>? withdrawnAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (policyVersion != null) 'policy_version': policyVersion,
      if (purpose != null) 'purpose': purpose,
      if (grantedAt != null) 'granted_at': grantedAt,
      if (withdrawnAt != null) 'withdrawn_at': withdrawnAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConsentRowsCompanion copyWith(
      {Value<String>? id,
      Value<String>? userId,
      Value<String>? policyVersion,
      Value<String>? purpose,
      Value<DateTime>? grantedAt,
      Value<DateTime?>? withdrawnAt,
      Value<int>? rowid}) {
    return ConsentRowsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      policyVersion: policyVersion ?? this.policyVersion,
      purpose: purpose ?? this.purpose,
      grantedAt: grantedAt ?? this.grantedAt,
      withdrawnAt: withdrawnAt ?? this.withdrawnAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (policyVersion.present) {
      map['policy_version'] = Variable<String>(policyVersion.value);
    }
    if (purpose.present) {
      map['purpose'] = Variable<String>(purpose.value);
    }
    if (grantedAt.present) {
      map['granted_at'] = Variable<DateTime>(grantedAt.value);
    }
    if (withdrawnAt.present) {
      map['withdrawn_at'] = Variable<DateTime>(withdrawnAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConsentRowsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('policyVersion: $policyVersion, ')
          ..write('purpose: $purpose, ')
          ..write('grantedAt: $grantedAt, ')
          ..write('withdrawnAt: $withdrawnAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DesignRowsTable extends DesignRows
    with TableInfo<$DesignRowsTable, DesignRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DesignRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
      'user_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
      'title', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _templateIdMeta =
      const VerificationMeta('templateId');
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
      'template_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _templateVersionMeta =
      const VerificationMeta('templateVersion');
  @override
  late final GeneratedColumn<int> templateVersion = GeneratedColumn<int>(
      'template_version', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _revisionMeta =
      const VerificationMeta('revision');
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
      'revision', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _bindingsJsonMeta =
      const VerificationMeta('bindingsJson');
  @override
  late final GeneratedColumn<String> bindingsJson = GeneratedColumn<String>(
      'bindings_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        userId,
        title,
        templateId,
        templateVersion,
        revision,
        bindingsJson,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'design_rows';
  @override
  VerificationContext validateIntegrity(Insertable<DesignRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(_userIdMeta,
          userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta));
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
          _titleMeta, title.isAcceptableOrUnknown(data['title']!, _titleMeta));
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
          _templateIdMeta,
          templateId.isAcceptableOrUnknown(
              data['template_id']!, _templateIdMeta));
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('template_version')) {
      context.handle(
          _templateVersionMeta,
          templateVersion.isAcceptableOrUnknown(
              data['template_version']!, _templateVersionMeta));
    } else if (isInserting) {
      context.missing(_templateVersionMeta);
    }
    if (data.containsKey('revision')) {
      context.handle(_revisionMeta,
          revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta));
    }
    if (data.containsKey('bindings_json')) {
      context.handle(
          _bindingsJsonMeta,
          bindingsJson.isAcceptableOrUnknown(
              data['bindings_json']!, _bindingsJsonMeta));
    } else if (isInserting) {
      context.missing(_bindingsJsonMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DesignRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DesignRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      userId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}user_id'])!,
      title: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}title'])!,
      templateId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}template_id'])!,
      templateVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}template_version'])!,
      revision: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}revision'])!,
      bindingsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}bindings_json'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $DesignRowsTable createAlias(String alias) {
    return $DesignRowsTable(attachedDatabase, alias);
  }
}

class DesignRow extends DataClass implements Insertable<DesignRow> {
  final String id;
  final String userId;
  final String title;
  final String templateId;
  final int templateVersion;
  final int revision;
  final String bindingsJson;
  final DateTime updatedAt;
  const DesignRow(
      {required this.id,
      required this.userId,
      required this.title,
      required this.templateId,
      required this.templateVersion,
      required this.revision,
      required this.bindingsJson,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['title'] = Variable<String>(title);
    map['template_id'] = Variable<String>(templateId);
    map['template_version'] = Variable<int>(templateVersion);
    map['revision'] = Variable<int>(revision);
    map['bindings_json'] = Variable<String>(bindingsJson);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DesignRowsCompanion toCompanion(bool nullToAbsent) {
    return DesignRowsCompanion(
      id: Value(id),
      userId: Value(userId),
      title: Value(title),
      templateId: Value(templateId),
      templateVersion: Value(templateVersion),
      revision: Value(revision),
      bindingsJson: Value(bindingsJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory DesignRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DesignRow(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      title: serializer.fromJson<String>(json['title']),
      templateId: serializer.fromJson<String>(json['templateId']),
      templateVersion: serializer.fromJson<int>(json['templateVersion']),
      revision: serializer.fromJson<int>(json['revision']),
      bindingsJson: serializer.fromJson<String>(json['bindingsJson']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'title': serializer.toJson<String>(title),
      'templateId': serializer.toJson<String>(templateId),
      'templateVersion': serializer.toJson<int>(templateVersion),
      'revision': serializer.toJson<int>(revision),
      'bindingsJson': serializer.toJson<String>(bindingsJson),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DesignRow copyWith(
          {String? id,
          String? userId,
          String? title,
          String? templateId,
          int? templateVersion,
          int? revision,
          String? bindingsJson,
          DateTime? updatedAt}) =>
      DesignRow(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        title: title ?? this.title,
        templateId: templateId ?? this.templateId,
        templateVersion: templateVersion ?? this.templateVersion,
        revision: revision ?? this.revision,
        bindingsJson: bindingsJson ?? this.bindingsJson,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  DesignRow copyWithCompanion(DesignRowsCompanion data) {
    return DesignRow(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      title: data.title.present ? data.title.value : this.title,
      templateId:
          data.templateId.present ? data.templateId.value : this.templateId,
      templateVersion: data.templateVersion.present
          ? data.templateVersion.value
          : this.templateVersion,
      revision: data.revision.present ? data.revision.value : this.revision,
      bindingsJson: data.bindingsJson.present
          ? data.bindingsJson.value
          : this.bindingsJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DesignRow(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('title: $title, ')
          ..write('templateId: $templateId, ')
          ..write('templateVersion: $templateVersion, ')
          ..write('revision: $revision, ')
          ..write('bindingsJson: $bindingsJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, userId, title, templateId,
      templateVersion, revision, bindingsJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DesignRow &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.title == this.title &&
          other.templateId == this.templateId &&
          other.templateVersion == this.templateVersion &&
          other.revision == this.revision &&
          other.bindingsJson == this.bindingsJson &&
          other.updatedAt == this.updatedAt);
}

class DesignRowsCompanion extends UpdateCompanion<DesignRow> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> title;
  final Value<String> templateId;
  final Value<int> templateVersion;
  final Value<int> revision;
  final Value<String> bindingsJson;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const DesignRowsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.title = const Value.absent(),
    this.templateId = const Value.absent(),
    this.templateVersion = const Value.absent(),
    this.revision = const Value.absent(),
    this.bindingsJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DesignRowsCompanion.insert({
    required String id,
    required String userId,
    required String title,
    required String templateId,
    required int templateVersion,
    this.revision = const Value.absent(),
    required String bindingsJson,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        userId = Value(userId),
        title = Value(title),
        templateId = Value(templateId),
        templateVersion = Value(templateVersion),
        bindingsJson = Value(bindingsJson),
        updatedAt = Value(updatedAt);
  static Insertable<DesignRow> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? title,
    Expression<String>? templateId,
    Expression<int>? templateVersion,
    Expression<int>? revision,
    Expression<String>? bindingsJson,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (title != null) 'title': title,
      if (templateId != null) 'template_id': templateId,
      if (templateVersion != null) 'template_version': templateVersion,
      if (revision != null) 'revision': revision,
      if (bindingsJson != null) 'bindings_json': bindingsJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DesignRowsCompanion copyWith(
      {Value<String>? id,
      Value<String>? userId,
      Value<String>? title,
      Value<String>? templateId,
      Value<int>? templateVersion,
      Value<int>? revision,
      Value<String>? bindingsJson,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return DesignRowsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      templateId: templateId ?? this.templateId,
      templateVersion: templateVersion ?? this.templateVersion,
      revision: revision ?? this.revision,
      bindingsJson: bindingsJson ?? this.bindingsJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (templateVersion.present) {
      map['template_version'] = Variable<int>(templateVersion.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (bindingsJson.present) {
      map['bindings_json'] = Variable<String>(bindingsJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DesignRowsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('title: $title, ')
          ..write('templateId: $templateId, ')
          ..write('templateVersion: $templateVersion, ')
          ..write('revision: $revision, ')
          ..write('bindingsJson: $bindingsJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProfileRowsTable profileRows = $ProfileRowsTable(this);
  late final $BusinessRowsTable businessRows = $BusinessRowsTable(this);
  late final $ConsentRowsTable consentRows = $ConsentRowsTable(this);
  late final $DesignRowsTable designRows = $DesignRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [profileRows, businessRows, consentRows, designRows];
}

typedef $$ProfileRowsTableCreateCompanionBuilder = ProfileRowsCompanion
    Function({
  required String userId,
  required String displayName,
  required String phone,
  Value<String> language,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$ProfileRowsTableUpdateCompanionBuilder = ProfileRowsCompanion
    Function({
  Value<String> userId,
  Value<String> displayName,
  Value<String> phone,
  Value<String> language,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$ProfileRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get language => $composableBuilder(
      column: $table.language, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ProfileRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get language => $composableBuilder(
      column: $table.language, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ProfileRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProfileRowsTable> {
  $$ProfileRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
      column: $table.displayName, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ProfileRowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ProfileRowsTable,
    ProfileRow,
    $$ProfileRowsTableFilterComposer,
    $$ProfileRowsTableOrderingComposer,
    $$ProfileRowsTableAnnotationComposer,
    $$ProfileRowsTableCreateCompanionBuilder,
    $$ProfileRowsTableUpdateCompanionBuilder,
    (ProfileRow, BaseReferences<_$AppDatabase, $ProfileRowsTable, ProfileRow>),
    ProfileRow,
    PrefetchHooks Function()> {
  $$ProfileRowsTableTableManager(_$AppDatabase db, $ProfileRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfileRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfileRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfileRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> userId = const Value.absent(),
            Value<String> displayName = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String> language = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfileRowsCompanion(
            userId: userId,
            displayName: displayName,
            phone: phone,
            language: language,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String userId,
            required String displayName,
            required String phone,
            Value<String> language = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              ProfileRowsCompanion.insert(
            userId: userId,
            displayName: displayName,
            phone: phone,
            language: language,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ProfileRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ProfileRowsTable,
    ProfileRow,
    $$ProfileRowsTableFilterComposer,
    $$ProfileRowsTableOrderingComposer,
    $$ProfileRowsTableAnnotationComposer,
    $$ProfileRowsTableCreateCompanionBuilder,
    $$ProfileRowsTableUpdateCompanionBuilder,
    (ProfileRow, BaseReferences<_$AppDatabase, $ProfileRowsTable, ProfileRow>),
    ProfileRow,
    PrefetchHooks Function()>;
typedef $$BusinessRowsTableCreateCompanionBuilder = BusinessRowsCompanion
    Function({
  required String id,
  required String userId,
  required String name,
  Value<String> tagline,
  Value<String> phone,
  Value<String> address,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$BusinessRowsTableUpdateCompanionBuilder = BusinessRowsCompanion
    Function({
  Value<String> id,
  Value<String> userId,
  Value<String> name,
  Value<String> tagline,
  Value<String> phone,
  Value<String> address,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$BusinessRowsTableFilterComposer
    extends Composer<_$AppDatabase, $BusinessRowsTable> {
  $$BusinessRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get tagline => $composableBuilder(
      column: $table.tagline, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$BusinessRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $BusinessRowsTable> {
  $$BusinessRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get tagline => $composableBuilder(
      column: $table.tagline, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$BusinessRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BusinessRowsTable> {
  $$BusinessRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get tagline =>
      $composableBuilder(column: $table.tagline, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$BusinessRowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $BusinessRowsTable,
    BusinessRow,
    $$BusinessRowsTableFilterComposer,
    $$BusinessRowsTableOrderingComposer,
    $$BusinessRowsTableAnnotationComposer,
    $$BusinessRowsTableCreateCompanionBuilder,
    $$BusinessRowsTableUpdateCompanionBuilder,
    (
      BusinessRow,
      BaseReferences<_$AppDatabase, $BusinessRowsTable, BusinessRow>
    ),
    BusinessRow,
    PrefetchHooks Function()> {
  $$BusinessRowsTableTableManager(_$AppDatabase db, $BusinessRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BusinessRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BusinessRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BusinessRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> tagline = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String> address = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              BusinessRowsCompanion(
            id: id,
            userId: userId,
            name: name,
            tagline: tagline,
            phone: phone,
            address: address,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String userId,
            required String name,
            Value<String> tagline = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String> address = const Value.absent(),
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              BusinessRowsCompanion.insert(
            id: id,
            userId: userId,
            name: name,
            tagline: tagline,
            phone: phone,
            address: address,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$BusinessRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $BusinessRowsTable,
    BusinessRow,
    $$BusinessRowsTableFilterComposer,
    $$BusinessRowsTableOrderingComposer,
    $$BusinessRowsTableAnnotationComposer,
    $$BusinessRowsTableCreateCompanionBuilder,
    $$BusinessRowsTableUpdateCompanionBuilder,
    (
      BusinessRow,
      BaseReferences<_$AppDatabase, $BusinessRowsTable, BusinessRow>
    ),
    BusinessRow,
    PrefetchHooks Function()>;
typedef $$ConsentRowsTableCreateCompanionBuilder = ConsentRowsCompanion
    Function({
  required String id,
  required String userId,
  required String policyVersion,
  required String purpose,
  required DateTime grantedAt,
  Value<DateTime?> withdrawnAt,
  Value<int> rowid,
});
typedef $$ConsentRowsTableUpdateCompanionBuilder = ConsentRowsCompanion
    Function({
  Value<String> id,
  Value<String> userId,
  Value<String> policyVersion,
  Value<String> purpose,
  Value<DateTime> grantedAt,
  Value<DateTime?> withdrawnAt,
  Value<int> rowid,
});

class $$ConsentRowsTableFilterComposer
    extends Composer<_$AppDatabase, $ConsentRowsTable> {
  $$ConsentRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get policyVersion => $composableBuilder(
      column: $table.policyVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get purpose => $composableBuilder(
      column: $table.purpose, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get grantedAt => $composableBuilder(
      column: $table.grantedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get withdrawnAt => $composableBuilder(
      column: $table.withdrawnAt, builder: (column) => ColumnFilters(column));
}

class $$ConsentRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $ConsentRowsTable> {
  $$ConsentRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get policyVersion => $composableBuilder(
      column: $table.policyVersion,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get purpose => $composableBuilder(
      column: $table.purpose, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get grantedAt => $composableBuilder(
      column: $table.grantedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get withdrawnAt => $composableBuilder(
      column: $table.withdrawnAt, builder: (column) => ColumnOrderings(column));
}

class $$ConsentRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ConsentRowsTable> {
  $$ConsentRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get policyVersion => $composableBuilder(
      column: $table.policyVersion, builder: (column) => column);

  GeneratedColumn<String> get purpose =>
      $composableBuilder(column: $table.purpose, builder: (column) => column);

  GeneratedColumn<DateTime> get grantedAt =>
      $composableBuilder(column: $table.grantedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get withdrawnAt => $composableBuilder(
      column: $table.withdrawnAt, builder: (column) => column);
}

class $$ConsentRowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ConsentRowsTable,
    ConsentRow,
    $$ConsentRowsTableFilterComposer,
    $$ConsentRowsTableOrderingComposer,
    $$ConsentRowsTableAnnotationComposer,
    $$ConsentRowsTableCreateCompanionBuilder,
    $$ConsentRowsTableUpdateCompanionBuilder,
    (ConsentRow, BaseReferences<_$AppDatabase, $ConsentRowsTable, ConsentRow>),
    ConsentRow,
    PrefetchHooks Function()> {
  $$ConsentRowsTableTableManager(_$AppDatabase db, $ConsentRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConsentRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConsentRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConsentRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> policyVersion = const Value.absent(),
            Value<String> purpose = const Value.absent(),
            Value<DateTime> grantedAt = const Value.absent(),
            Value<DateTime?> withdrawnAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConsentRowsCompanion(
            id: id,
            userId: userId,
            policyVersion: policyVersion,
            purpose: purpose,
            grantedAt: grantedAt,
            withdrawnAt: withdrawnAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String userId,
            required String policyVersion,
            required String purpose,
            required DateTime grantedAt,
            Value<DateTime?> withdrawnAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ConsentRowsCompanion.insert(
            id: id,
            userId: userId,
            policyVersion: policyVersion,
            purpose: purpose,
            grantedAt: grantedAt,
            withdrawnAt: withdrawnAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ConsentRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ConsentRowsTable,
    ConsentRow,
    $$ConsentRowsTableFilterComposer,
    $$ConsentRowsTableOrderingComposer,
    $$ConsentRowsTableAnnotationComposer,
    $$ConsentRowsTableCreateCompanionBuilder,
    $$ConsentRowsTableUpdateCompanionBuilder,
    (ConsentRow, BaseReferences<_$AppDatabase, $ConsentRowsTable, ConsentRow>),
    ConsentRow,
    PrefetchHooks Function()>;
typedef $$DesignRowsTableCreateCompanionBuilder = DesignRowsCompanion Function({
  required String id,
  required String userId,
  required String title,
  required String templateId,
  required int templateVersion,
  Value<int> revision,
  required String bindingsJson,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$DesignRowsTableUpdateCompanionBuilder = DesignRowsCompanion Function({
  Value<String> id,
  Value<String> userId,
  Value<String> title,
  Value<String> templateId,
  Value<int> templateVersion,
  Value<int> revision,
  Value<String> bindingsJson,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$DesignRowsTableFilterComposer
    extends Composer<_$AppDatabase, $DesignRowsTable> {
  $$DesignRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get templateVersion => $composableBuilder(
      column: $table.templateVersion,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get revision => $composableBuilder(
      column: $table.revision, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bindingsJson => $composableBuilder(
      column: $table.bindingsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$DesignRowsTableOrderingComposer
    extends Composer<_$AppDatabase, $DesignRowsTable> {
  $$DesignRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get userId => $composableBuilder(
      column: $table.userId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get title => $composableBuilder(
      column: $table.title, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get templateVersion => $composableBuilder(
      column: $table.templateVersion,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get revision => $composableBuilder(
      column: $table.revision, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bindingsJson => $composableBuilder(
      column: $table.bindingsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$DesignRowsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DesignRowsTable> {
  $$DesignRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get templateId => $composableBuilder(
      column: $table.templateId, builder: (column) => column);

  GeneratedColumn<int> get templateVersion => $composableBuilder(
      column: $table.templateVersion, builder: (column) => column);

  GeneratedColumn<int> get revision =>
      $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get bindingsJson => $composableBuilder(
      column: $table.bindingsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$DesignRowsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $DesignRowsTable,
    DesignRow,
    $$DesignRowsTableFilterComposer,
    $$DesignRowsTableOrderingComposer,
    $$DesignRowsTableAnnotationComposer,
    $$DesignRowsTableCreateCompanionBuilder,
    $$DesignRowsTableUpdateCompanionBuilder,
    (DesignRow, BaseReferences<_$AppDatabase, $DesignRowsTable, DesignRow>),
    DesignRow,
    PrefetchHooks Function()> {
  $$DesignRowsTableTableManager(_$AppDatabase db, $DesignRowsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DesignRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DesignRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DesignRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> userId = const Value.absent(),
            Value<String> title = const Value.absent(),
            Value<String> templateId = const Value.absent(),
            Value<int> templateVersion = const Value.absent(),
            Value<int> revision = const Value.absent(),
            Value<String> bindingsJson = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              DesignRowsCompanion(
            id: id,
            userId: userId,
            title: title,
            templateId: templateId,
            templateVersion: templateVersion,
            revision: revision,
            bindingsJson: bindingsJson,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String userId,
            required String title,
            required String templateId,
            required int templateVersion,
            Value<int> revision = const Value.absent(),
            required String bindingsJson,
            required DateTime updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              DesignRowsCompanion.insert(
            id: id,
            userId: userId,
            title: title,
            templateId: templateId,
            templateVersion: templateVersion,
            revision: revision,
            bindingsJson: bindingsJson,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$DesignRowsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $DesignRowsTable,
    DesignRow,
    $$DesignRowsTableFilterComposer,
    $$DesignRowsTableOrderingComposer,
    $$DesignRowsTableAnnotationComposer,
    $$DesignRowsTableCreateCompanionBuilder,
    $$DesignRowsTableUpdateCompanionBuilder,
    (DesignRow, BaseReferences<_$AppDatabase, $DesignRowsTable, DesignRow>),
    DesignRow,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProfileRowsTableTableManager get profileRows =>
      $$ProfileRowsTableTableManager(_db, _db.profileRows);
  $$BusinessRowsTableTableManager get businessRows =>
      $$BusinessRowsTableTableManager(_db, _db.businessRows);
  $$ConsentRowsTableTableManager get consentRows =>
      $$ConsentRowsTableTableManager(_db, _db.consentRows);
  $$DesignRowsTableTableManager get designRows =>
      $$DesignRowsTableTableManager(_db, _db.designRows);
}
