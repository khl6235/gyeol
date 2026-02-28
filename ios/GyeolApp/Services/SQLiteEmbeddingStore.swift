#if os(iOS)
import Foundation
import SQLite3
import GyeolCore

enum SQLiteEmbeddingStoreError: LocalizedError {
    case openDatabase
    case prepareStatement
    case executeStatement

    var errorDescription: String? {
        switch self {
        case .openDatabase:
            return "임베딩 데이터베이스를 열 수 없어요."
        case .prepareStatement:
            return "데이터베이스 쿼리를 준비하지 못했어요."
        case .executeStatement:
            return "데이터베이스 쿼리를 실행하지 못했어요."
        }
    }
}

actor SQLiteEmbeddingStore {
    private let db: OpaquePointer
    private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    init(databaseURL: URL) throws {
        var handle: OpaquePointer?
        if sqlite3_open(databaseURL.path, &handle) != SQLITE_OK {
            throw SQLiteEmbeddingStoreError.openDatabase
        }

        guard let handle else {
            throw SQLiteEmbeddingStoreError.openDatabase
        }

        self.db = handle

        try execute(
            sql: """
            CREATE TABLE IF NOT EXISTS embeddings (
                asset_id TEXT PRIMARY KEY,
                vector BLOB NOT NULL,
                updated_at REAL NOT NULL
            );
            """
        )
    }

    deinit {
        sqlite3_close(db)
    }

    func upsert(_ record: EmbeddingRecord) throws {
        let sql = """
        INSERT INTO embeddings (asset_id, vector, updated_at)
        VALUES (?, ?, ?)
        ON CONFLICT(asset_id) DO UPDATE SET
            vector = excluded.vector,
            updated_at = excluded.updated_at;
        """

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }
        defer { sqlite3_finalize(statement) }

        guard let statement else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }

        sqlite3_bind_text(statement, 1, record.assetId, -1, sqliteTransient)

        let blob = record.vector.withUnsafeBufferPointer { Data(buffer: $0) }
        blob.withUnsafeBytes { bytes in
            sqlite3_bind_blob(statement, 2, bytes.baseAddress, Int32(bytes.count), sqliteTransient)
        }

        sqlite3_bind_double(statement, 3, record.updatedAt.timeIntervalSince1970)

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteEmbeddingStoreError.executeStatement
        }
    }

    func loadAll() throws -> [EmbeddingRecord] {
        let sql = "SELECT asset_id, vector, updated_at FROM embeddings"

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }
        defer { sqlite3_finalize(statement) }

        guard let statement else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }

        var records: [EmbeddingRecord] = []

        while sqlite3_step(statement) == SQLITE_ROW {
            guard let cAssetId = sqlite3_column_text(statement, 0) else {
                continue
            }

            let assetId = String(cString: cAssetId)
            let updatedAt = Date(timeIntervalSince1970: sqlite3_column_double(statement, 2))

            guard let blobPtr = sqlite3_column_blob(statement, 1) else {
                continue
            }

            let blobSize = Int(sqlite3_column_bytes(statement, 1))
            let data = Data(bytes: blobPtr, count: blobSize)

            let vector = data.withUnsafeBytes { rawBuffer -> [Float] in
                let typed = rawBuffer.bindMemory(to: Float.self)
                return Array(typed)
            }

            records.append(
                EmbeddingRecord(assetId: assetId, vector: vector, updatedAt: updatedAt)
            )
        }

        return records
    }

    private func execute(sql: String) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }
        defer { sqlite3_finalize(statement) }

        guard let statement else {
            throw SQLiteEmbeddingStoreError.prepareStatement
        }

        guard sqlite3_step(statement) == SQLITE_DONE else {
            throw SQLiteEmbeddingStoreError.executeStatement
        }
    }
}
#endif
