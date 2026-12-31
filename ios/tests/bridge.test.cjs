const vm = require('node:vm');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const {File} = require('node:buffer');
const messages=[], elements={export:{},status:{}};
let imported;
const context={window:{webkit:{messageHandlers:{swoop:{postMessage:m=>messages.push(m)}}}},
 document:{getElementById:id=>elements[id]},flights:[{id:'test'}],File,Uint8Array,atob,
 importFiles:async files=>{imported=files}};
context.AndroidExport = new Proxy({}, {get:(_,k)=>context.window.AndroidExport[k]});
vm.createContext(context);
vm.runInContext(fs.readFileSync('SwoopIQ/Web/ios-bridge.js','utf8'),context);
(async()=>{
 elements.export.onclick();
 assert.equal(messages[0].action,'session');
 assert.equal(JSON.parse(messages[0].text)[0].id,'test');
 context.window.AndroidExport.saveReport('event,height\nrecovery,12');
 assert.equal(messages[1].action,'report');
 context.window.print();assert.equal(messages[2].action,'print');
 const source='time,altitude\n0,100\n1,90';
 context.window.swoopImport([{name:'flight.csv',data:Buffer.from(source).toString('base64')}]);
 assert.equal(imported[0].name,'flight.csv');
 assert.equal(await imported[0].text(),source);
 console.log('PASS: native session/report/print messages and CSV byte roundtrip');
})();
