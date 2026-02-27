import * as fs from 'fs';

async function downloadPublicCsv(id: string, file: string) {
  const url = `https://docs.google.com/spreadsheets/d/${id}/export?format=csv`;
  const response = await fetch(url);
  const data = await response.text();
  fs.writeFileSync(file, data);
}

// https://docs.google.com/spreadsheets/d/1AYbld-z3m-lUDLbyriB0cSI45BS2yZLZmqx61ZB3YrY/edit?gid=1039277270#gid=1039277270
if (!fs.existsSync('clubs.csv')) await downloadPublicCsv('1AYbld-z3m-lUDLbyriB0cSI45BS2yZLZmqx61ZB3YrY', 'clubs.csv');