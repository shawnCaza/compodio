# ************************************************************
# Sequel Ace SQL dump
# Version 20039
#
# https://sequel-ace.com/
# https://github.com/Sequel-Ace/Sequel-Ace
#
# Host: localhost (MySQL 9.3.0)
# Database: compodio
# Generation Time: 2025-04-24 20:42:07 +0000
# ************************************************************


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
SET NAMES utf8mb4;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE='NO_AUTO_VALUE_ON_ZERO', SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;


# Dump of table all_tags
# ------------------------------------------------------------

CREATE TABLE `all_tags` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `tag` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `freq` int NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `tag` (`tag`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



# Dump of table episodes
# ------------------------------------------------------------

CREATE TABLE `episodes` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `show_id` int DEFAULT NULL,
  `mp3` varchar(300) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `ep_date` datetime DEFAULT NULL,
  `file_size` int DEFAULT NULL,
  `modified` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `added_timestamp` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `ai_desc` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `ai_desc2` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `ai_title` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `broadcast_host` varchar(150) DEFAULT NULL,
  `original_show_id` int unsigned DEFAULT NULL,
  `source_title` text DEFAULT NULL,
  `broadcast_date` date DEFAULT NULL,
  `broadcast_time` time DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `show_id_2` (`show_id`,`ep_date`),
  KEY `show_id` (`show_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



# Dump of table ext_feed_links
# ------------------------------------------------------------

CREATE TABLE `ext_feed_links` (
  `show_id` int unsigned NOT NULL,
  `link` varchar(300) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `feedType` enum('apple','apple_video','spotify','google','rss','podbean','soundcloud') CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  UNIQUE KEY `show_id_2` (`show_id`,`feedType`),
  KEY `show_id` (`show_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



# Dump of table show_images
# ------------------------------------------------------------

CREATE TABLE `show_images` (
  `show_id` int NOT NULL,
  `sizes` json NOT NULL,
  `last_updt` datetime DEFAULT NULL,
  `dom_colours` json DEFAULT NULL,
  `synched` tinyint(1) DEFAULT NULL,
  PRIMARY KEY (`show_id`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1;



# Dump of table show_tags
# ------------------------------------------------------------

CREATE TABLE `show_tags` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `show_id` int DEFAULT NULL,
  `tag_id` int DEFAULT NULL,
  `frequency` int DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `tag_show_group` (`show_id`,`tag_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;



# Dump of table shows
# ------------------------------------------------------------

CREATE TABLE `shows` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `showName` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `source` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `img` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `desc` varchar(4000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `host` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `internal_link` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `ext_link` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `email` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `duration` int DEFAULT NULL,
  `slug` varchar(300) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `lang` varchar(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `canonical_show_id` int unsigned DEFAULT NULL,
  `ai_desc` varchar(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `show_source` (`showName`,`source`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;




/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;
/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;

CREATE TABLE IF NOT EXISTS show_interactions (
    browser_hash BINARY(32) NOT NULL,
    show_id INT UNSIGNED NOT NULL,
    action_type ENUM('view', 'station', 'subscribe') NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, show_id, action_type),
    KEY audience_viewers (show_id, action_type, last_seen, browser_hash),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_show_interactions
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM show_interactions
       WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;

CREATE TABLE IF NOT EXISTS tag_searches (
    browser_hash BINARY(32) NOT NULL,
    submission_id BINARY(16) NOT NULL,
    tag_id INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, submission_id),
    KEY shared_tag (tag_id, last_seen, browser_hash),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_tag_searches
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM tag_searches WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;

CREATE TABLE IF NOT EXISTS taddy_show_checks (
    show_id INT UNSIGNED NOT NULL,
    checked_at DATETIME(6) NOT NULL,
    PRIMARY KEY (show_id),
    CONSTRAINT taddy_show_checks_show_fk FOREIGN KEY (show_id) REFERENCES shows (id)
        ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS episode_show_checks (
    show_id INT UNSIGNED NOT NULL,
    last_attempt_at DATETIME(6) NOT NULL,
    last_success_at DATETIME(6) DEFAULT NULL,
    retry_after DATETIME(6) DEFAULT NULL,
    PRIMARY KEY (show_id),
    CONSTRAINT episode_show_checks_show_fk FOREIGN KEY (show_id) REFERENCES shows (id)
        ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS tag_clicks (
    browser_hash BINARY(32) NOT NULL,
    tag_id INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, tag_id),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS episode_listens (
    browser_hash BINARY(32) NOT NULL,
    episode_id INT UNSIGNED NOT NULL,
    session_id BINARY(16) NOT NULL,
    listened_seconds INT UNSIGNED NOT NULL,
    last_seen DATETIME(6) NOT NULL,
    PRIMARY KEY (browser_hash, episode_id, session_id),
    KEY audience_episode_listens (episode_id, last_seen),
    KEY expiry (last_seen)
) ENGINE=InnoDB;

CREATE EVENT IF NOT EXISTS purge_expired_tag_clicks
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM tag_clicks WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;

CREATE EVENT IF NOT EXISTS purge_expired_episode_listens
    ON SCHEDULE EVERY 1 DAY
    DO DELETE FROM episode_listens WHERE last_seen <= UTC_TIMESTAMP(6) - INTERVAL 365 DAY;
