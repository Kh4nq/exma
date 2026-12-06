// Validate a local annotation file without changing it. Seed locks identity/exposure.
'use strict';
const fs=require('node:fs'),path=require('node:path');
const A=require('./annotation_core.js'),check=require('./schema_check.js');
const read=p=>JSON.parse(fs.readFileSync(p,'utf8').replace(/^\uFEFF/,''));
if(process.argv.length<3||process.argv.length>4)throw Error('Usage: node validate.cjs annotations.json [identity-seed.json]');
const data=read(process.argv[2]),seed=read(process.argv[3]||process.argv[2]);
const errors=check(data,read(path.join(__dirname,'schema.json')));
if(!errors.length)errors.push(...A.validate(data,seed));
if(errors.length){console.error(errors.join('\n'));process.exitCode=1;}
else console.log(`PASS annotation schema/identity/review: ${data.receipts.length} receipts`);
