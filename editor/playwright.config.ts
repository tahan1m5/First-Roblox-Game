import {defineConfig} from '@playwright/test';
export default defineConfig({
  testDir:'tests',
  testMatch:'**/*.browser.ts',
  workers:1,
  timeout:90_000,
  use:{
    viewport:{width:1440,height:920},
    actionTimeout:12000,
    screenshot:'only-on-failure',
    baseURL:'http://127.0.0.1:4173',
    launchOptions:{
      executablePath:process.env.EDITOR_CHROMIUM||undefined,
      args:['--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'],
    },
  },
  webServer:{command:'npm run preview -- --host 127.0.0.1 --port 4173 --strictPort',url:'http://127.0.0.1:4173',reuseExistingServer:!process.env.CI},
});
