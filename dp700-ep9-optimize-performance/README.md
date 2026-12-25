# DP-700 Episode 9: Optimize Performance Across Microsoft Fabric

Companion demo code for **Data with VC** — [DP-700 Must-Know: Optimize Performance in Fabric (+12 Traps)](https://youtu.be/_ax9vjjzqpM).

All demos use synthetic data generated directly inside Microsoft Fabric — no external data sources, no API keys, and zero extra cost in a Fabric trial workspace.

## Video & Shorts
- **Full video:** [DP-700 Must-Know: Optimize Performance in Fabric (+12 Traps)](https://youtu.be/_ax9vjjzqpM)
- **Short 1:** [Your Lakehouse Is Slow. Which Command Won't Speed It Up?](https://youtube.com/shorts/jTccRYSXtz0)
- **Short 2:** [A New Fabric Workspace. Is V-Order On by Default?](https://youtube.com/shorts/BtypS35Et7Q)
- **Short 3:** [Eventhouse: Keep Recent Data Fast, but Keep a Year Queryable. Which Setting?](https://youtube.com/shorts/6-Wi7SseiC0)
- **Series playlist:** [DP-700 Playlist](https://www.youtube.com/playlist?list=PLCxIgqHGSpdE)

## Demo Files

| File | Topic | Where to Run |
|---|---|---|
| `01-spark-lakehouse-liquid-clustering-and-vacuum.py` | Liquid clustering (`CLUSTER BY`, `ALTER TABLE`, `OPTIMIZE FULL`), small-file compaction (`OPTIMIZE`), and `VACUUM` (`DRY RUN` & retention check) | Microsoft Fabric Notebook attached to a Lakehouse (`# COMMAND ----------` separates cells) |
| `02-warehouse-result-set-cache-and-stats.sql` | Warehouse result-set caching (`sys.databases`, Messages tab cache hit, `GETDATE()` non-cached contrast, `queryinsights.exec_requests_history`) and auto-created statistics (`sys.stats`) | Microsoft Fabric Warehouse SQL query editor |
| `03-eventhouse-policies.kql` | KQL commands to inspect Eventhouse database retention and caching policies | Eventhouse KQL queryset |
| `03-eventhouse-ui-walkthrough.md` | Step-by-step UI walkthrough for Eventhouse Caching vs. Retention policies (and the `caching <= retention` rule) | Eventhouse KQL database → **Database** tab → **Manage** → **Data policies** |

## Quick Setup
1. Create a fresh Microsoft Fabric workspace (e.g., `DP700-Ep9-Demo`).
2. **Lakehouse & Spark:** Create a Lakehouse, attach a Notebook, and import `01-spark-lakehouse-liquid-clustering-and-vacuum.py` (or paste cell by cell). Run cells top to bottom.
3. **Warehouse:** Create a Warehouse, open a new SQL query, and run the **Setup** section of `02-warehouse-result-set-cache-and-stats.sql` to generate `dbo.SalesFact` (1,000,000 rows), then run each query section in order.
4. **Eventhouse:** Create an Eventhouse (with its default KQL database) and follow `03-eventhouse-ui-walkthrough.md` and `03-eventhouse-policies.kql`.

> **Safety Warning:** Do **not** run `ALTER DATABASE CURRENT SET VORDER = OFF;` on a Warehouse you plan to keep. Disabling V-Order on a Fabric Warehouse is **irreversible**; the statement is included as a commented-out reference only.

## Cleanup
Drop the demo tables (`sales`, `small_files`, `dbo.SalesFact`, `dbo.gen_n100`) or delete your dedicated demo workspace when finished.

---
*Not affiliated with or endorsed by Microsoft. Not official exam content.*
