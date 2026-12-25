# Eventhouse Caching vs. Retention Policies (UI Walkthrough)

Companion guide for **DP-700 Episode 9**: [Optimize Performance in Fabric (+12 Traps)](https://youtu.be/_ax9vjjzqpM).

No sample data is required — database-level policies can be configured on an empty Eventhouse KQL database.

## Steps

1. Open your Eventhouse KQL database in Microsoft Fabric.
2. Go to the **Database** tab → **Manage** → **Data policies**.
   - By default, both **Retention** and **Caching** start with **Unlimited** toggled On (toggling Unlimited off allows up to 36,500 days).
3. Toggle **Unlimited** off for both, set **Retention** to `30` days and **Caching** to `7` days, and click **Done**.
   - The database details pane updates to `7 Days` (caching) and `30 Days` (retention).
   - *(Optional)* Run `.show database <YourKqlDatabaseName> policy retention` and `.show database <YourKqlDatabaseName> policy caching` from `03-eventhouse-policies.kql` to confirm via KQL.
4. Re-open **Data policies** and try setting **Caching** to `60` days while **Retention** is `30` days.
   - Fabric displays the inline validation message `"Must be lower or equal to retention"` and disables the **Done** button.
5. Click **Cancel** to leave the database at `30` days retention / `7` days caching.

## Key Rule
- **Caching policy** controls how much recent data stays in hot SSD cache for fast queries.
- **Retention policy** controls how long data remains queryable before it is purged.
- **Exam rule:** The caching period must always be **less than or equal to** the retention period (`caching <= retention`).
