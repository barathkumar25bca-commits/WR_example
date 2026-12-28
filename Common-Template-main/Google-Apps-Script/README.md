# Harvest Crate Estimator — Google Apps Script

A responsive Google Apps Script web app for planning harvest crates. It calculates whole crates with `ceil(harvest weight / crate capacity)`, keeps calculation records in Google Sheets, and provides dashboards, history, reports and CSV downloads.

## Features

- Home dashboard with total calculations, total harvest weight, total crates and recent activity.
- Calculator for Tomato, Potato, Onion, Carrot, Cabbage and named custom produce.
- Positive-number validation in the browser and again on the server.
- Result details for crop, harvest weight, crate capacity, required crates and total capacity.
- Google Sheets-backed history with record editing, individual deletion and confirmed clear-all.
- Report table with crop search, crop type and date filters, plus CSV export of matching records.
- Settings page with calculation instructions and a local deletion-confirmation preference.
- Responsive layouts for mobile, tablet and desktop; no external libraries or image assets.

## Deploy

1. Create a project at [script.google.com](https://script.google.com/).
2. In **Project Settings**, enable **Show "appsscript.json" manifest file in editor**.
3. Replace the default `Code.gs` with this folder's `Code.gs`.
4. Add an HTML file named `Index` and paste in this folder's `Index.html`.
5. Replace the manifest with this folder's `appsscript.json`.
6. Select **Deploy → New deployment → Web app**.
7. Set **Execute as** to **Me**. The first app request creates a spreadsheet named **Harvest Crate Estimator Records** in the deploying account's Drive and stores its ID in Script Properties. Google Sheets automatically receives the calculation headers.
8. Restrict **Who has access** to the farmers or organization who should use this deployment. This deployment shares one calculation database with its allowed users; it is not a private per-user history.
9. Authorize the requested Google Sheets and Drive access, deploy, and open the web app URL.

The app does not rely on a pre-existing spreadsheet ID or sample records. Do not remove or rename the generated spreadsheet's `Calculations` tab or its header row. Deploy a new version after changing the source.

## Local verification

The Google Apps Script HTML service provides `google.script.run`, and `Code.gs` uses Apps Script services including `SpreadsheetApp`, `PropertiesService`, `LockService` and `Utilities`. The Google Sheets integration requires authorization and must be verified from the deployed web app.
