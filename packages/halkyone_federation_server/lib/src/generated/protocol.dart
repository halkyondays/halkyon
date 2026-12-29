/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;

import 'activity_pub_activity.dart' as _i1kzhk0z;
import 'activity_pub_delivery.dart' as _ifvje623;
import 'activity_pub_follower.dart' as _ipi2yz2w;
import 'activity_pub_following.dart' as _inles1c2;
import 'activity_pub_received.dart' as _iknmv14c;
import 'activity_pub_remote_actor.dart' as _ikh507ji;
import 'federation_blocked_domain.dart' as _iguv11xl;
import 'federation_identity.dart' as _inp3k4bt;
export 'activity_pub_activity.dart';
export 'activity_pub_delivery.dart';
export 'activity_pub_follower.dart';
export 'activity_pub_following.dart';
export 'activity_pub_received.dart';
export 'activity_pub_remote_actor.dart';
export 'federation_blocked_domain.dart';
export 'federation_identity.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  final Set<_is.SerializationManager> _hostProtocols = {};

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_i1kzhk0z.ActivityPubActivity>,
          _is.getType<_ifvje623.ActivityPubDelivery>,
          _is.getType<_ipi2yz2w.ActivityPubFollower>,
          _is.getType<_inles1c2.ActivityPubFollowing>,
          _is.getType<_iknmv14c.ActivityPubReceived>,
          _is.getType<_ikh507ji.ActivityPubRemoteActor>,
          _is.getType<_iguv11xl.FederationBlockedDomain>,
          _is.getType<_inp3k4bt.FederationIdentity>,
          _is.getType<_i1kzhk0z.ActivityPubActivity?>,
          _is.getType<_ifvje623.ActivityPubDelivery?>,
          _is.getType<_ipi2yz2w.ActivityPubFollower?>,
          _is.getType<_inles1c2.ActivityPubFollowing?>,
          _is.getType<_iknmv14c.ActivityPubReceived?>,
          _is.getType<_ikh507ji.ActivityPubRemoteActor?>,
          _is.getType<_iguv11xl.FederationBlockedDomain?>,
          _is.getType<_inp3k4bt.FederationIdentity?>,
        ],
        modules: const [_isp.Protocol.new],
        classNames: const [
          'ActivityPubActivity',
          'ActivityPubDelivery',
          'ActivityPubFollower',
          'ActivityPubFollowing',
          'ActivityPubReceived',
          'ActivityPubRemoteActor',
          'FederationBlockedDomain',
          'FederationIdentity',
        ],
        classNamePrefix: 'halkyone_federation.',
      );

  static List<_isp.TableDefinition> get targetTableDefinitions =>
      _ownTableDefinitions;

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'activitypub_activity',
      dartName: 'ActivityPubActivity',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sender',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'document',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isPublic',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'object',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_activity_name_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_activity_outbox_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sender',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'isPublic',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'name',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_activity_object_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'object',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'activitypub_delivery',
      dartName: 'ActivityPubDelivery',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'activityId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'target',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isActor',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'host',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'orderingKey',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'attempts',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
        ),
        _isp.ColumnDefinition(
          name: 'dueAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'activitypub_delivery_fk_0',
          columns: ['activityId'],
          referenceTable: 'activitypub_activity',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_delivery_due_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'dueAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_delivery_order_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'orderingKey',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'id',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_delivery_activity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'activityId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'activitypub_follower',
      dartName: 'ActivityPubFollower',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'identifier',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'remoteActorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'activity',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isAccepted',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'activitypub_follower_fk_0',
          columns: ['remoteActorId'],
          referenceTable: 'activitypub_remote_actor',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_follower_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'identifier',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'remoteActorId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_follower_remote_actor_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'remoteActorId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'activitypub_following',
      dartName: 'ActivityPubFollowing',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'identifier',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'remoteActorId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'activity',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'isAccepted',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'activitypub_following_fk_0',
          columns: ['remoteActorId'],
          referenceTable: 'activitypub_remote_actor',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_following_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'identifier',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'remoteActorId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_following_remote_actor_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'remoteActorId',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_following_activity_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'activity',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'activitypub_received',
      dartName: 'ActivityPubReceived',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'activity',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'inbox',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'receivedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_received_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'activity',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'inbox',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_received_at_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'receivedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'activitypub_remote_actor',
      dartName: 'ActivityPubRemoteActor',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'uri',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'host',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'document',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'inbox',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'sharedInbox',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'fetchedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'activitypub_remote_actor_uri_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'uri',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'activitypub_remote_actor_fetched_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'fetchedAt',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'federation_blocked_domain',
      dartName: 'FederationBlockedDomain',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'domain',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'federation_blocked_domain_domain_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'domain',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'federation_identity',
      dartName: 'FederationIdentity',
      schema: 'public',
      module: 'halkyone_federation',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue?',
          columnDefault: 'random_v7',
        ),
        _isp.ColumnDefinition(
          name: 'identifier',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'rsaKey',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
        _isp.ColumnDefinition(
          name: 'ed25519Key',
          columnType: _isp.ColumnType.bytea,
          isNullable: true,
          dartType: 'dart:typed_data:ByteData?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
        _isp.ColumnDefinition(
          name: 'deletedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: true,
          dartType: 'DateTime?',
        ),
      ],
      foreignKeys: [],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'federation_identity_identifier_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'identifier',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  void registerHostProtocol(
    String projectName,
    _is.SerializationManager protocol,
  ) {
    _hostProtocols.add(protocol);
  }

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.normalizeClassName(
        _is.ProtocolDeserialization.readClassName(data),
        prefix: 'halkyone_federation.',
      );

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = _is.ProtocolDeserialization.normalizeClassName(
      rawDataClassName,
      prefix: 'halkyone_federation.',
    );
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _i1kzhk0z.ActivityPubActivity) {
      return _i1kzhk0z.ActivityPubActivity.fromJson(data) as T;
    }
    if (t == _ifvje623.ActivityPubDelivery) {
      return _ifvje623.ActivityPubDelivery.fromJson(data) as T;
    }
    if (t == _ipi2yz2w.ActivityPubFollower) {
      return _ipi2yz2w.ActivityPubFollower.fromJson(data) as T;
    }
    if (t == _inles1c2.ActivityPubFollowing) {
      return _inles1c2.ActivityPubFollowing.fromJson(data) as T;
    }
    if (t == _iknmv14c.ActivityPubReceived) {
      return _iknmv14c.ActivityPubReceived.fromJson(data) as T;
    }
    if (t == _ikh507ji.ActivityPubRemoteActor) {
      return _ikh507ji.ActivityPubRemoteActor.fromJson(data) as T;
    }
    if (t == _iguv11xl.FederationBlockedDomain) {
      return _iguv11xl.FederationBlockedDomain.fromJson(data) as T;
    }
    if (t == _inp3k4bt.FederationIdentity) {
      return _inp3k4bt.FederationIdentity.fromJson(data) as T;
    }
    if (t == _is.getType<_i1kzhk0z.ActivityPubActivity?>()) {
      return (data != null
              ? _i1kzhk0z.ActivityPubActivity.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ifvje623.ActivityPubDelivery?>()) {
      return (data != null
              ? _ifvje623.ActivityPubDelivery.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ipi2yz2w.ActivityPubFollower?>()) {
      return (data != null
              ? _ipi2yz2w.ActivityPubFollower.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_inles1c2.ActivityPubFollowing?>()) {
      return (data != null
              ? _inles1c2.ActivityPubFollowing.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iknmv14c.ActivityPubReceived?>()) {
      return (data != null
              ? _iknmv14c.ActivityPubReceived.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ikh507ji.ActivityPubRemoteActor?>()) {
      return (data != null
              ? _ikh507ji.ActivityPubRemoteActor.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iguv11xl.FederationBlockedDomain?>()) {
      return (data != null
              ? _iguv11xl.FederationBlockedDomain.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_inp3k4bt.FederationIdentity?>()) {
      return (data != null ? _inp3k4bt.FederationIdentity.fromJson(data) : null)
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _i1kzhk0z.ActivityPubActivity => 'ActivityPubActivity',
      _ifvje623.ActivityPubDelivery => 'ActivityPubDelivery',
      _ipi2yz2w.ActivityPubFollower => 'ActivityPubFollower',
      _inles1c2.ActivityPubFollowing => 'ActivityPubFollowing',
      _iknmv14c.ActivityPubReceived => 'ActivityPubReceived',
      _ikh507ji.ActivityPubRemoteActor => 'ActivityPubRemoteActor',
      _iguv11xl.FederationBlockedDomain => 'FederationBlockedDomain',
      _inp3k4bt.FederationIdentity => 'FederationIdentity',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst(
        'halkyone_federation.',
        '',
      );
    }

    switch (data) {
      case _i1kzhk0z.ActivityPubActivity():
        return 'ActivityPubActivity';
      case _ifvje623.ActivityPubDelivery():
        return 'ActivityPubDelivery';
      case _ipi2yz2w.ActivityPubFollower():
        return 'ActivityPubFollower';
      case _inles1c2.ActivityPubFollowing():
        return 'ActivityPubFollowing';
      case _iknmv14c.ActivityPubReceived():
        return 'ActivityPubReceived';
      case _ikh507ji.ActivityPubRemoteActor():
        return 'ActivityPubRemoteActor';
      case _iguv11xl.FederationBlockedDomain():
        return 'FederationBlockedDomain';
      case _inp3k4bt.FederationIdentity():
        return 'FederationIdentity';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'ActivityPubActivity') {
      return deserialize<_i1kzhk0z.ActivityPubActivity>(data['data']);
    }
    if (dataClassName == 'ActivityPubDelivery') {
      return deserialize<_ifvje623.ActivityPubDelivery>(data['data']);
    }
    if (dataClassName == 'ActivityPubFollower') {
      return deserialize<_ipi2yz2w.ActivityPubFollower>(data['data']);
    }
    if (dataClassName == 'ActivityPubFollowing') {
      return deserialize<_inles1c2.ActivityPubFollowing>(data['data']);
    }
    if (dataClassName == 'ActivityPubReceived') {
      return deserialize<_iknmv14c.ActivityPubReceived>(data['data']);
    }
    if (dataClassName == 'ActivityPubRemoteActor') {
      return deserialize<_ikh507ji.ActivityPubRemoteActor>(data['data']);
    }
    if (dataClassName == 'FederationBlockedDomain') {
      return deserialize<_iguv11xl.FederationBlockedDomain>(data['data']);
    }
    if (dataClassName == 'FederationIdentity') {
      return deserialize<_inp3k4bt.FederationIdentity>(data['data']);
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  @override
  Object? dynamicFieldToJson(
    Object? object, {
    bool forProtocol = false,
  }) {
    if ((object is List || object is Set || object is Map) ||
        getClassNameForObject(object) != null) {
      return super.dynamicFieldToJson(object, forProtocol: forProtocol);
    }
    for (final protocol in _hostProtocols) {
      final className = protocol.getClassNameForObject(object);
      if (className == null) continue;
      final host = protocol.getModuleName();
      final wrapped = {
        'className': className.contains('.') ? className : '$host.$className',
        'data': object,
      };
      return forProtocol
          ? _is.SerializationManager.toEncodableForProtocol(wrapped)
          : _is.SerializationManager.toEncodable(wrapped);
    }
    return super.dynamicFieldToJson(object, forProtocol: forProtocol);
  }

  @override
  dynamic deserializeDynamicFieldValue(Object? value) {
    if (value == null) return null;
    if (value is! Map<String, dynamic> || value['className'] is! String) {
      throw FormatException(
        'Dynamic fields are encoded as a Map with className and data, but got '
        '${value.runtimeType} instead.',
      );
    }
    final className = value['className'] as String;
    for (final protocol in _hostProtocols) {
      final host = protocol.getModuleName();
      final hostPrefix = '$host.';
      if (className.startsWith(hostPrefix)) {
        final strippedClassName = className.substring(hostPrefix.length);
        if (strippedClassName.contains('.')) {
          throw FormatException(
            'Dynamic field className must not use multiple prefixes: $className',
          );
        }
        final hostData = Map<String, dynamic>.from(value);
        hostData['className'] = strippedClassName;
        return protocol.deserializeByClassName(hostData);
      }
    }
    if (className.contains('.')) {
      for (final protocol in _hostProtocols) {
        try {
          return protocol.deserializeByClassName(value);
        } on _is.DeserializationClassNameNotFoundException catch (_) {}
      }
    }
    return deserializeByClassName(value);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _i1kzhk0z.ActivityPubActivity:
        return _i1kzhk0z.ActivityPubActivity.t;
      case _ifvje623.ActivityPubDelivery:
        return _ifvje623.ActivityPubDelivery.t;
      case _ipi2yz2w.ActivityPubFollower:
        return _ipi2yz2w.ActivityPubFollower.t;
      case _inles1c2.ActivityPubFollowing:
        return _inles1c2.ActivityPubFollowing.t;
      case _iknmv14c.ActivityPubReceived:
        return _iknmv14c.ActivityPubReceived.t;
      case _ikh507ji.ActivityPubRemoteActor:
        return _ikh507ji.ActivityPubRemoteActor.t;
      case _iguv11xl.FederationBlockedDomain:
        return _iguv11xl.FederationBlockedDomain.t;
      case _inp3k4bt.FederationIdentity:
        return _inp3k4bt.FederationIdentity.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'halkyone_federation';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _isp.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
