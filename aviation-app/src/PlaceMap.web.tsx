import React from 'react';
import {View} from 'react-native';
import {T} from './ui';
export interface Pin{name:string;lat:number;lon:number;count:number}
export const PlaceMap=({pins}:{pins:Pin[];onPick:(n:string)=>void})=><View style={{padding:16}}><T>The map shows on the phone. {pins.length} pins.</T></View>;
