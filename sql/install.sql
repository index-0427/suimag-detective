CREATE TABLE IF NOT EXISTS `suimag_detective_profiles` (
    `citizenid` VARCHAR(50) NOT NULL,
    `reputation` INT NOT NULL DEFAULT 0,
    `heat` INT NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`citizenid`)
);
