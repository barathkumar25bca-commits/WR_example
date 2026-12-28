const DATABASE_ID_PROPERTY = 'harvestCrateDatabaseId';
const DATABASE_SHEET_NAME = 'Calculations';
const DATABASE_HEADERS = [
  'ID',
  'Calculated At',
  'Produce',
  'Harvest Weight (kg)',
  'Crate Capacity (kg)',
  'Required Crates',
  'Total Capacity (kg)'
];

function doGet() {
  return HtmlService.createHtmlOutputFromFile('Index')
    .setTitle('Harvest Crate Estimator')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1');
}

function getAppData() {
  return withDatabaseLock_(function () {
    return { history: readHistory_() };
  });
}

function calculateAndSaveEstimate(input) {
  const record = createEstimate_(input);
  return withDatabaseLock_(function () {
    const sheet = getDatabaseSheet_();
    sheet.appendRow(toSheetRow_(record));
    return { estimate: record, history: readHistoryFromSheet_(sheet) };
  });
}

function updateEstimate(id, input) {
  if (typeof id !== 'string' || !id.trim()) {
    throw new Error('Choose a valid estimate to update.');
  }
  const updated = createEstimate_(input);
  updated.id = id.trim();

  return withDatabaseLock_(function () {
    const sheet = getDatabaseSheet_();
    const row = findRecordRow_(sheet, updated.id);
    if (row === -1) {
      throw new Error('That estimate is no longer available. Refresh and try again.');
    }
    sheet.getRange(row, 1, 1, DATABASE_HEADERS.length).setValues([toSheetRow_(updated)]);
    return { estimate: updated, history: readHistoryFromSheet_(sheet) };
  });
}

function deleteEstimate(id) {
  if (typeof id !== 'string' || !id.trim()) {
    throw new Error('Choose a valid estimate to delete.');
  }

  return withDatabaseLock_(function () {
    const sheet = getDatabaseSheet_();
    const row = findRecordRow_(sheet, id.trim());
    if (row === -1) {
      throw new Error('That estimate is no longer available. Refresh and try again.');
    }
    sheet.deleteRow(row);
    return { history: readHistoryFromSheet_(sheet) };
  });
}

function deleteAllEstimates() {
  return withDatabaseLock_(function () {
    const sheet = getDatabaseSheet_();
    const lastRow = sheet.getLastRow();
    if (lastRow > 1) {
      sheet.deleteRows(2, lastRow - 1);
    }
    return { history: [] };
  });
}

function createEstimate_(input) {
  if (!input || typeof input !== 'object') {
    throw new Error('Enter a harvest weight, crate capacity, and produce name.');
  }

  const harvestWeightKg = positiveNumber_(input.harvestWeightKg, 'Harvest weight');
  const crateCapacityKg = positiveNumber_(input.crateCapacityKg, 'Crate capacity');
  const produce = cleanProduce_(input.produce);
  const ratio = harvestWeightKg / crateCapacityKg;
  const requiredCrates = Math.max(1, Math.ceil(ratio));
  const totalCapacityKg = requiredCrates * crateCapacityKg;

  if (!Number.isFinite(ratio) || !Number.isSafeInteger(requiredCrates) ||
      !Number.isFinite(totalCapacityKg)) {
    throw new Error('These values produce a crate count that is too large. Check the amounts and try again.');
  }

  const rawSpareCapacityKg = Math.max(0, totalCapacityKg - harvestWeightKg);
  const roundingToleranceKg = Math.max(harvestWeightKg, totalCapacityKg) * Number.EPSILON * 4;
  return {
    id: Utilities.getUuid(),
    calculatedAt: new Date().toISOString(),
    produce: produce,
    harvestWeightKg: harvestWeightKg,
    crateCapacityKg: crateCapacityKg,
    requiredCrates: requiredCrates,
    totalCapacityKg: totalCapacityKg,
    spareCapacityKg: rawSpareCapacityKg <= roundingToleranceKg ? 0 : rawSpareCapacityKg
  };
}

function positiveNumber_(value, label) {
  if (typeof value !== 'number' && typeof value !== 'string') {
    throw new Error(label + ' must be a number greater than zero.');
  }

  const normalized = String(value).trim();
  const number = Number(normalized);
  if (!normalized || !Number.isFinite(number) || number <= 0) {
    throw new Error(label + ' must be a number greater than zero.');
  }
  return number;
}

function cleanProduce_(value) {
  if (typeof value !== 'string') {
    throw new Error('Choose a produce type.');
  }
  const produce = value.trim();
  if (!produce || produce.length > 80 || /[\u0000-\u001f\u007f]/.test(produce)) {
    throw new Error('Enter a valid produce name (up to 80 characters).');
  }
  return produce;
}

function readHistory_() {
  return readHistoryFromSheet_(getDatabaseSheet_());
}

function readHistoryFromSheet_(sheet) {
  const lastRow = sheet.getLastRow();
  if (lastRow < 2) {
    return [];
  }

  const rows = sheet.getRange(2, 1, lastRow - 1, DATABASE_HEADERS.length).getValues();
  return rows.map(function (row) {
    const calculatedAt = row[1] instanceof Date ? row[1] : new Date(row[1]);
    if (!Number.isFinite(calculatedAt.getTime())) {
      throw new Error('A saved calculation date is invalid. Check the Google Sheet data or contact the app owner.');
    }
    const totalCapacityKg = Number(row[6]);
    const harvestWeightKg = Number(row[3]);
    const rawSpareCapacityKg = Math.max(0, totalCapacityKg - harvestWeightKg);
    const roundingToleranceKg = Math.max(totalCapacityKg, harvestWeightKg) * Number.EPSILON * 4;
    const record = {
      id: String(row[0] || ''),
      calculatedAt: calculatedAt.toISOString(),
      produce: String(row[2] || ''),
      harvestWeightKg: harvestWeightKg,
      crateCapacityKg: Number(row[4]),
      requiredCrates: Number(row[5]),
      totalCapacityKg: totalCapacityKg,
      spareCapacityKg: rawSpareCapacityKg <= roundingToleranceKg ? 0 : rawSpareCapacityKg
    };
    if (!record.id || !record.produce ||
        !Number.isFinite(record.harvestWeightKg) || record.harvestWeightKg <= 0 ||
        !Number.isFinite(record.crateCapacityKg) || record.crateCapacityKg <= 0 ||
        !Number.isSafeInteger(record.requiredCrates) || record.requiredCrates <= 0 ||
        !Number.isFinite(record.totalCapacityKg) ||
        Math.max(1, Math.ceil(record.harvestWeightKg / record.crateCapacityKg)) !== record.requiredCrates ||
        Math.abs(record.totalCapacityKg - record.requiredCrates * record.crateCapacityKg) >
          Math.max(record.totalCapacityKg, record.crateCapacityKg) * Number.EPSILON * 8) {
      throw new Error('A saved calculation record is invalid. Check the Google Sheet data or contact the app owner.');
    }
    return record;
  }).sort(function (left, right) {
    return right.calculatedAt.localeCompare(left.calculatedAt);
  });
}

function getDatabaseSheet_() {
  const properties = PropertiesService.getScriptProperties();
  let spreadsheetId = properties.getProperty(DATABASE_ID_PROPERTY);
  let spreadsheet;

  if (spreadsheetId) {
    spreadsheet = SpreadsheetApp.openById(spreadsheetId);
  } else {
    spreadsheet = SpreadsheetApp.create('Harvest Crate Estimator Records');
    spreadsheetId = spreadsheet.getId();
    properties.setProperty(DATABASE_ID_PROPERTY, spreadsheetId);
  }

  let sheet = spreadsheet.getSheetByName(DATABASE_SHEET_NAME);
  if (!sheet) {
    const sheets = spreadsheet.getSheets();
    if (sheets.length === 1 && sheets[0].getLastRow() === 0) {
      sheet = sheets[0].setName(DATABASE_SHEET_NAME);
    } else {
      sheet = spreadsheet.insertSheet(DATABASE_SHEET_NAME);
    }
  }

  const headerRange = sheet.getRange(1, 1, 1, DATABASE_HEADERS.length);
  const headers = headerRange.getDisplayValues()[0];
  if (headers.every(function (header) { return !header; })) {
    headerRange.setValues([DATABASE_HEADERS]);
    sheet.setFrozenRows(1);
    sheet.getRange('C:C').setNumberFormat('@');
    sheet.getRange('B:B').setNumberFormat('yyyy-mm-dd hh:mm:ss');
  } else if (DATABASE_HEADERS.some(function (header, index) { return headers[index] !== header; })) {
    throw new Error('The saved spreadsheet has unexpected headers. Restore the Harvest Crate Estimator headers before continuing.');
  }

  return sheet;
}

function toSheetRow_(record) {
  return [
    record.id,
    new Date(record.calculatedAt),
    record.produce,
    record.harvestWeightKg,
    record.crateCapacityKg,
    record.requiredCrates,
    record.totalCapacityKg
  ];
}

function findRecordRow_(sheet, id) {
  const lastRow = sheet.getLastRow();
  if (lastRow < 2) {
    return -1;
  }
  const match = sheet.getRange(2, 1, lastRow - 1, 1)
    .createTextFinder(id)
    .matchEntireCell(true)
    .findNext();
  return match ? match.getRow() : -1;
}

function withDatabaseLock_(action) {
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    return action();
  } finally {
    lock.releaseLock();
  }
}
