import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AuthProvider } from '../../context/AuthContext';
import { auth } from '../../services/api';
import RegisterPage from './RegisterPage';

vi.mock('react-i18next', () => {
  const t = (key) => key;
  return { useTranslation: () => ({ t }) };
});
vi.mock('../../services/api', () => ({ auth: { register: vi.fn() } }));

async function fillAndSubmit(container, username) {
  const user = userEvent.setup();
  const field = (name) => container.querySelector(`input[name="${name}"]`);
  await user.type(field('email'), 'prueba@example.com');
  await user.type(field('username'), username);
  await user.type(field('password'), 'Pass1234@');
  await user.type(field('confirmPassword'), 'Pass1234@');
  await user.click(screen.getByText('auth:terms_accept').previousSibling);
  await user.click(screen.getByRole('button', { name: 'auth:create_account' }));
}

const renderPage = () => render(
  <MemoryRouter><AuthProvider><RegisterPage /></AuthProvider></MemoryRouter>,
).container;

describe('RegisterPage', () => {
  beforeEach(() => { localStorage.clear(); auth.register.mockReset(); });

  it.each(['Andres Gomez', 'andrés', 'andres-gomez'])('explica por que "%s" no es valido y no lo envia', async (name) => {
    await fillAndSubmit(renderPage(), name);
    expect(screen.getByText('auth:username_format')).toBeInTheDocument();
    expect(auth.register).not.toHaveBeenCalled();
  });

  it('envia un usuario valido', async () => {
    auth.register.mockResolvedValue({ data: { accessToken: 'a', refreshToken: 'r', user: { id: 1 } } });
    await fillAndSubmit(renderPage(), 'andres_gomez');
    await waitFor(() => expect(auth.register).toHaveBeenCalledWith('prueba@example.com', 'andres_gomez', 'Pass1234@'));
  });

  it('muestra el detalle cuando el servidor rechaza un campo', async () => {
    auth.register.mockRejectedValue({ response: { data: { message: 'Request validation failed', fieldErrors: { username: 'Detalle del servidor' } } } });
    await fillAndSubmit(renderPage(), 'andres_gomez');
    expect(await screen.findByText('Detalle del servidor')).toBeInTheDocument();
  });
});
