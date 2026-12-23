import { defineConfig } from "vite";

import appConfig from "../excalidraw-app/vite.config.mts";

/** The app's production build without the type checker, which only costs RAM here. */
export default defineConfig(async (env) => {
  const config = await appConfig(env);
  const plugins = (await Promise.all((config.plugins ?? []).flat())).flat();

  return {
    ...config,
    plugins: plugins.filter(
      (plugin) =>
        !(plugin && "name" in plugin && plugin.name === "vite-plugin-checker"),
    ),
  };
});
