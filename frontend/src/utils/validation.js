// Email y usuario usan las mismas reglas que RegisterRequest.java en el backend.
export const validateEmail = (email) =>
  /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/.test(email);

export const validatePassword = (password) =>
  password.length >= 8 && /[A-Z]/.test(password) && /[0-9]/.test(password);

export const normalizeUsername = (username) => username.trim().replace(/\s+/g, ' ');

export const validateUsername = (username) =>
  username.length >= 3 && username.length <= 30 && /^[\p{L}0-9_]+( [\p{L}0-9_]+)*$/u.test(username);

export const validateTaskTitle = (title) =>
  title.length >= 1 && title.length <= 255;

export const validateTaskDescription = (description) =>
  !description || description.length <= 2000;

export const validateCategoryName = (name) =>
  name.length >= 1 && name.length <= 50;

export const validateTagName = (name) =>
  name.length >= 1 && name.length <= 30;
