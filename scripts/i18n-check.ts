import { dictionaryDiff, emptyKeys, dictionaryKeys, translate } from '../src/i18n/index';
import { createFormatters } from '../src/i18n/format';

console.log('en keys:', dictionaryKeys('en').length, 'ar keys:', dictionaryKeys('ar').length);
console.log('diff:', JSON.stringify(dictionaryDiff()));
console.log('empty:', JSON.stringify(emptyKeys()));
console.log('ar sample:', translate('ar', 'home.results.title', { count: 4 }));
console.log('en sample:', translate('en', 'home.results.title', { count: 4 }));
const f = createFormatters('ar');
console.log('ar money:', f.money(4500000), '| date:', f.date('2027-06-12'), '| pct:', f.percent(0.07));
const g = createFormatters('en');
console.log('en money:', g.money(4500000), '| date:', g.date('2027-06-12'), '| pct:', g.percent(0.07));
