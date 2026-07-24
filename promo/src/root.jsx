import React from 'react';
import {Composition} from 'remotion';
import {TokenScopeLaunch} from './TokenScopeLaunch.jsx';

export const Root = () => (
  <Composition
    id="TokenScopeLaunch"
    component={TokenScopeLaunch}
    durationInFrames={2700}
    fps={60}
    width={1920}
    height={1080}
  />
);
