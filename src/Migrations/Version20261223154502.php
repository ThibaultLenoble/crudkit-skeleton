<?php

declare(strict_types=1);

namespace App\Migrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261223154502 extends AbstractMigration
{
    public function getDescription(): string
    {
        return '';
    }

    public function up(Schema $schema): void
    {
        // this up() migration is auto-generated, please modify it to your needs
        $this->addSql(<<<'SQL'
            CREATE TABLE app_user (
                id UUID NOT NULL,
                email VARCHAR(180) NOT NULL,
                roles JSON NOT NULL,
                password VARCHAR(255) NOT NULL,
                enabled BOOLEAN DEFAULT true NOT NULL,
                locale VARCHAR(12) DEFAULT NULL,
                created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
                password_reset_hash VARCHAR(64) DEFAULT NULL,
                password_reset_expires_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                totp_secret VARCHAR(128) DEFAULT NULL,
                backup_code_hashes JSON DEFAULT '[]' NOT NULL,
                session_stamp VARCHAR(32) DEFAULT '' NOT NULL,
                PRIMARY KEY (id)
            )
        SQL);
        $this->addSql('CREATE UNIQUE INDEX UNIQ_88BDF3E9E7927C74 ON app_user (email)');
        $this->addSql('CREATE UNIQUE INDEX UNIQ_88BDF3E9F36413D1 ON app_user (password_reset_hash)');
        $this->addSql(<<<'SQL'
            CREATE TABLE core_api_token (
                id UUID NOT NULL,
                created_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
                name VARCHAR(100) NOT NULL,
                token_hash VARCHAR(64) NOT NULL,
                expires_at TIMESTAMP(0) WITHOUT TIME ZONE DEFAULT NULL,
                user_id UUID NOT NULL,
                PRIMARY KEY (id)
            )
        SQL);
        $this->addSql('CREATE UNIQUE INDEX UNIQ_34C2C5CFB3BC57DA ON core_api_token (token_hash)');
        $this->addSql('CREATE INDEX IDX_34C2C5CFA76ED395 ON core_api_token (user_id)');
        $this->addSql(<<<'SQL'
            CREATE TABLE core_audit_log (
                id UUID NOT NULL,
                occurred_at TIMESTAMP(0) WITHOUT TIME ZONE NOT NULL,
                action VARCHAR(20) NOT NULL,
                actor VARCHAR(180) DEFAULT NULL,
                entity_type VARCHAR(60) DEFAULT NULL,
                entity_id VARCHAR(64) DEFAULT NULL,
                entity_label VARCHAR(255) DEFAULT NULL,
                changes JSON DEFAULT NULL,
                ip VARCHAR(45) DEFAULT NULL,
                PRIMARY KEY (id)
            )
        SQL);
        $this->addSql('CREATE INDEX core_audit_log_occurred_at ON core_audit_log (occurred_at)');
        $this->addSql('CREATE INDEX core_audit_log_action ON core_audit_log (action)');
        $this->addSql('CREATE INDEX core_audit_log_actor ON core_audit_log (actor)');
        $this->addSql('CREATE INDEX core_audit_log_entity ON core_audit_log (entity_type, entity_id)');
        $this->addSql(<<<'SQL'
            CREATE TABLE core_permission (
                id UUID NOT NULL,
                attribute VARCHAR(120) NOT NULL,
                roles JSON NOT NULL,
                PRIMARY KEY (id)
            )
        SQL);
        $this->addSql('CREATE UNIQUE INDEX UNIQ_DC05164BFA7AEFFB ON core_permission (attribute)');
        $this->addSql(<<<'SQL'
            CREATE TABLE core_role (
                id UUID NOT NULL,
                code VARCHAR(60) NOT NULL,
                label VARCHAR(100) NOT NULL,
                parents JSON NOT NULL,
                PRIMARY KEY (id)
            )
        SQL);
        $this->addSql('CREATE UNIQUE INDEX UNIQ_658C495F77153098 ON core_role (code)');
        $this->addSql(<<<'SQL'
            ALTER TABLE
                core_api_token
            ADD
                CONSTRAINT FK_34C2C5CFA76ED395 FOREIGN KEY (user_id) REFERENCES app_user (id) ON DELETE CASCADE NOT DEFERRABLE
        SQL);
    }

    public function down(Schema $schema): void
    {
        // this down() migration is auto-generated, please modify it to your needs
        $this->addSql('ALTER TABLE core_api_token DROP CONSTRAINT FK_34C2C5CFA76ED395');
        $this->addSql('DROP TABLE app_user');
        $this->addSql('DROP TABLE core_api_token');
        $this->addSql('DROP TABLE core_audit_log');
        $this->addSql('DROP TABLE core_permission');
        $this->addSql('DROP TABLE core_role');
    }
}
