// The app's bundler (Vite) resolves CSS modules; tsc only needs their shape.
declare module "*.module.css" {
  const classes: { readonly [name: string]: string };
  export default classes;
}
